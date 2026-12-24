
#!/usr/bin/env bash

set -Eeuo pipefail

MANAGER_IP="${1:?Informe o IP do manager}"
WORKER_IP="${2:?Informe o IP do worker}"

TOKEN_FILE="/vagrant/.swarm/worker.token"

echo "[INFO] Configurando o worker $(hostname)..."

# Verificar se o Docker está ativo
systemctl is-active --quiet docker

# Consultar o estado atual do Swarm
SWARM_STATE=$(docker info --format '{{.Swarm.LocalNodeState}}')

case "$SWARM_STATE" in

    active)
        if [[ "$(docker info --format '{{.Swarm.ControlAvailable}}')" == "true" ]]; then
            echo "[ERRO] Este nó já possui função de manager."
            exit 1
        fi

        echo "[INFO] O worker já pertence a um cluster."
        exit 0
        ;;

    inactive)
        echo "[INFO] Worker disponível para ingressar no cluster."
        ;;

    *)
        echo "[ERRO] Estado inesperado: $SWARM_STATE"
        exit 1
        ;;

esac

# Aguardar a disponibilização do token
for ((attempt=1; attempt<=60; attempt++)); do

    if [[ -s "$TOKEN_FILE" ]]; then
        break
    fi

    echo "[INFO] Aguardando o manager: tentativa ${attempt}/60"
    sleep 5

done

# Validar a existência do token
if [[ ! -s "$TOKEN_FILE" ]]; then
    echo "[ERRO] Token de autenticação não encontrado."
    exit 1
fi

# Ler o token sem exibir seu conteúdo
TOKEN=$(cat "$TOKEN_FILE")

# Ingressar no cluster Swarm
docker swarm join \
    --token "$TOKEN" \
    --advertise-addr "$WORKER_IP" \
    --data-path-addr "$WORKER_IP" \
    "${MANAGER_IP}:2377"

unset TOKEN

# Validar a participação no cluster
if [[ "$(docker info --format '{{.Swarm.LocalNodeState}}')" != "active" ]]; then
    echo "[ERRO] Falha ao ingressar no cluster."
    exit 1
fi

echo "[OK] Worker $(hostname) integrado ao Swarm."
