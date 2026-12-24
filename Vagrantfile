
# -*- mode: ruby -*-
# vi: set ft=ruby :

# Endereço IP do Swarm Manager
manager_ip = "192.168.56.20"

# Definição das máquinas virtuais
machines = {
  "master" => {
    ip: manager_ip,
    memory: 2048,
    cpus: 2,
    role: "manager"
  },
  "node01" => {
    ip: "192.168.56.21",
    memory: 1024,
    cpus: 1,
    role: "worker"
  },
  "node02" => {
    ip: "192.168.56.22",
    memory: 1024,
    cpus: 1,
    role: "worker"
  },
  "node03" => {
    ip: "192.168.56.23",
    memory: 1024,
    cpus: 1,
    role: "worker"
  }
}

Vagrant.configure("2") do |config|

  # Imagem base
  config.vm.box = "bento/ubuntu-24.04"
  config.vm.box_version = "202510.26.0"

  # Tempo limite de inicialização
  config.vm.boot_timeout = 600

  machines.each do |name, settings|

    config.vm.define name do |machine|

      # Identificação do servidor
      machine.vm.hostname = name

      # Rede privada com endereço IP fixo
      machine.vm.network "private_network",
        ip: settings[:ip]

      # Configuração do VirtualBox
      machine.vm.provider "virtualbox" do |vb|
        vb.name = "swarm-lab-#{name}"
        vb.memory = settings[:memory]
        vb.cpus = settings[:cpus]
        vb.gui = false
      end

      # Instalação automatizada do Docker
      machine.vm.provision "shell",
        path: "scripts/install-docker.sh"

      # Configuração do cluster Swarm
      if settings[:role] == "manager"

        machine.vm.provision "shell",
          path: "scripts/init-manager.sh",
          args: [manager_ip]

      else

        machine.vm.provision "shell",
          path: "scripts/join-worker.sh",
          args: [manager_ip, settings[:ip]]

      end

    end

  end

end
