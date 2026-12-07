# -*- mode: ruby -*-
# 2 VM Ubuntu 22.04 : un serveur k3s et un agent.
# Fonctionne avec VirtualBox (par défaut) ou VMware Workstation Pro.
#
#   vagrant up --provider=virtualbox
#   vagrant up --provider=vmware_desktop   (plugin vagrant-vmware-desktop requis)

SERVER_IP = ENV.fetch("SERVER_IP", "192.168.56.10")
AGENT_IP  = ENV.fetch("AGENT_IP",  "192.168.56.11")

NODES = [
  { name: "k3s-server",  ip: SERVER_IP, role: "server",
    memory: ENV.fetch("SERVER_MEMORY", "5120").to_i, cpus: ENV.fetch("SERVER_CPUS", "2").to_i },
  { name: "k3s-agent-1", ip: AGENT_IP,  role: "agent",
    memory: ENV.fetch("AGENT_MEMORY", "4096").to_i,  cpus: ENV.fetch("AGENT_CPUS", "2").to_i },
]

Vagrant.configure("2") do |config|
  config.vm.box = "bento/ubuntu-22.04"
  config.vm.box_check_update = false

  NODES.each do |node|
    config.vm.define node[:name] do |machine|
      machine.vm.hostname = node[:name]
      machine.vm.network "private_network", ip: node[:ip]

      machine.vm.provider "virtualbox" do |vb|
        vb.name   = node[:name]
        vb.memory = node[:memory]
        vb.cpus   = node[:cpus]
      end

      machine.vm.provider "vmware_desktop" do |vm|
        vm.gui = false
        vm.vmx["displayName"] = node[:name]
        vm.vmx["memsize"]     = node[:memory].to_s
        vm.vmx["numvcpus"]    = node[:cpus].to_s
      end

      # Ansible est exécuté dans la VM (ansible_local) : pas besoin d'Ansible sur ton PC,
      # ce qui fonctionne aussi sous Windows.
      machine.vm.provision "shell", inline: <<-SHELL
        apt-get update -qq
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ansible
      SHELL

      machine.vm.provision "ansible_local" do |ansible|
        ansible.install       = false
        ansible.playbook      = "ansible/k3s.yml"
        ansible.extra_vars    = {
          k3s_role:  node[:role],
          node_ip:   node[:ip],
          server_ip: SERVER_IP,
        }
      end
    end
  end
end
