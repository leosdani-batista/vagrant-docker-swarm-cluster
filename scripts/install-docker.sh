
#!/usr/bin/env bash

set -Eeuo pipefail

export DEBIAN_FRONTEND=noninteractive

echo "[INFO] Instalando Docker em $(hostname)..."

# Atualizar os índices dos repositórios Ubuntu
apt-get update

# Instalar dependências
apt-get install -y ca-certificates curl

# Criar diretório para chaves GPG
install -m 0755 -d /etc/apt/keyrings

# Baixar a chave oficial do Docker
curl -fsSL \
    https://download.docker.com/linux/ubuntu/gpg \
    -o /etc/apt/keyrings/docker.asc

chmod a+r /etc/apt/keyrings/docker.asc

# Identificar a versão do Ubuntu
source /etc/os-release

# Adicionar o repositório oficial do Docker
cat > /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${UBUNTU_CODENAME:-$VERSION_CODENAME}
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

# Atualizar os índices incluindo o repositório Docker
apt-get update

# Instalar Docker Engine e seus componentes
apt-get install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

# Habilitar e iniciar o Docker
systemctl enable --now docker

# Adicionar o usuário vagrant ao grupo docker
usermod -aG docker vagrant

# Validar a instalação
systemctl is-active --quiet docker

docker --version
docker compose version

echo "[OK] Docker instalado em $(hostname)."
