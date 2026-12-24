
#!/usr/bin/env bash

set -Eeuo pipefail

MANAGER_IP="${1:?Informe o IP do manager}"
TOKEN_DIR="/vagrant/.swarm"
TOKEN_FILE="${TOKEN_DIR}/worker.token"

echo "[INFO] Configurando o Swarm Manager..."

# Verificar se o Docker está ativo
systemctl is-active --quiet docker

# Consultar o estado atual do Swarm
SWARM_STATE=$(docker info --format '{{.Swarm.LocalNodeState}}')

case "$SWARM_STATE" in

    inactive)
        echo "[INFO] Inicializando o cluster Swarm..."

        docker swarm init \
            --advertise-addr "$MANAGER_IP" \
            --listen-addr "${MANAGER_IP}:2377" \
            --data-path-addr "$MANAGER_IP" \
            >/dev/null
        ;;

    active)
        echo "[INFO] O nó já pertence a um cluster Swarm."
        ;;

    *)
        echo "[ERRO] Estado inesperado: $SWARM_STATE"
        exit 1
        ;;

esac

# Confirmar a função de manager
if [[ "$(docker info --format '{{.Swarm.ControlAvailable}}')" != "true" ]]; then
    echo "[ERRO] Este nó não é um manager."
    exit 1
fi

# Gerar o arquivo temporário de autenticação
umask 077
mkdir -p "$TOKEN_DIR"

docker swarm join-token -q worker > "${TOKEN_FILE}.tmp"

mv -f "${TOKEN_FILE}.tmp" "$TOKEN_FILE"

echo "[OK] Token de worker disponibilizado."

# Validar o estado do cluster
docker node ls

echo "[OK] Swarm Manager configurado."
