import os
import sys

from fastapi.testclient import TestClient

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from main import app  # noqa: E402

client = TestClient(app)


def test_root_returns_message_and_version():
    response = client.get("/")
    assert response.status_code == 200
    body = response.json()
    assert "message" in body
    assert "version" in body


def test_health_is_ok():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_metrics_expose_request_counter():
    client.get("/health")
    response = client.get("/metrics")
    assert response.status_code == 200
    assert "demo_app_requests_total" in response.text


def test_unknown_path_is_counted_as_unmatched():
    response = client.get("/does-not-exist-123")
    assert response.status_code == 404
    metrics = client.get("/metrics").text
    assert 'path="unmatched"' in metrics
    assert "does-not-exist-123" not in metrics
