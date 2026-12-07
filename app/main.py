"""Application de démonstration déployée par la plateforme DevSecOps.

Elle expose :
  /         message + version de l'image (injectée à la construction)
  /health   sonde de vie pour Kubernetes
  /metrics  métriques au format Prometheus (utilisées à l'étape monitoring)
"""
import os

from fastapi import FastAPI, Request, Response
from prometheus_client import CONTENT_TYPE_LATEST, Counter, generate_latest

APP_VERSION = os.getenv("APP_VERSION", "dev")

app = FastAPI(title="DevSecOps Demo App", version=APP_VERSION)

REQUESTS = Counter(
    "demo_app_requests_total",
    "Nombre de requêtes HTTP reçues",
    ["path", "status"],
)


@app.middleware("http")
async def count_requests(request: Request, call_next):
    response = await call_next(request)
    if request.url.path != "/metrics":
        # On utilise le gabarit de la route (et non l'URL brute) pour éviter une
        # explosion du nombre de séries si quelqu'un demande des URL aléatoires.
        route = request.scope.get("route")
        path = route.path if route else "unmatched"
        REQUESTS.labels(path=path, status=str(response.status_code)).inc()
    return response


@app.get("/")
def root():
    return {"message": "Hello from the DevSecOps platform v2", "version": APP_VERSION}


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/metrics", include_in_schema=False)
def metrics():
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)
