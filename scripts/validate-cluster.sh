
#!/usr/bin/env bash

set -Eeuo pipefail

EXPECTED_NODES=4
EXPECTED_MANAGER="master"
EXPECTED_WORKERS=("node01" "node02" "node03")

echo "=========================================="
echo "  Validacao do Cluster Docker Swarm"
echo "=========================================="

# Função para interromper a validação
fail() {
    echo "[ERRO] $1" >&2
    exit 1
}

# Verificar o serviço Docker
systemctl is-active --quiet docker \
    || fail "O Docker nao esta ativo."

echo "[OK] Docker ativo."

# Verificar o estado do Swarm
[[ "$(docker info --format '{{.Swarm.LocalNodeState}}')" == "active" ]] \
    || fail "O Swarm nao esta ativo."

echo "[OK] Swarm ativo."

# Verificar a função do nó local
[[ "$(docker info --format '{{.Swarm.ControlAvailable}}')" == "true" ]] \
    || fail "Execute este script no manager."

echo "[OK] Funcao de manager confirmada."

# Aguardar a disponibilidade dos quatro nós
for ((attempt=1; attempt<=30; attempt++)); do

    TOTAL_NODES=$(docker node ls -q | wc -l)

    READY_NODES=$(docker node ls \
        --format '{{.Status}} {{.Availability}}' \
        | awk '$1 == "Ready" && $2 == "Active" {n++} END {print n+0}')

    if [[ "$TOTAL_NODES" -eq "$EXPECTED_NODES" &&
          "$READY_NODES" -eq "$EXPECTED_NODES" ]]; then
        break
    fi

    echo "[INFO] Aguardando os nos: ${attempt}/30"
    sleep 5

done

# Validar a quantidade de nós
[[ "$TOTAL_NODES" -eq "$EXPECTED_NODES" ]] \
    || fail "Quantidade incorreta de nos: $TOTAL_NODES"

echo "[OK] Quatro nos registrados."

# Validar o estado dos nós
[[ "$READY_NODES" -eq "$EXPECTED_NODES" ]] \
    || fail "Nem todos os nos estao Ready e Active."

echo "[OK] Todos os nos estao Ready e Active."

# Validar a quantidade de managers
MANAGERS=$(docker node ls --filter role=manager -q | wc -l)

[[ "$MANAGERS" -eq 1 ]] \
    || fail "Quantidade incorreta de managers."

echo "[OK] Um manager registrado."

# Validar o nome e a função do manager
MANAGER_ROLE=$(docker node inspect "$EXPECTED_MANAGER" \
    --format '{{.Spec.Role}}')

[[ "$MANAGER_ROLE" == "manager" ]] \
    || fail "O master nao possui a funcao de manager."

MANAGER_STATUS=$(docker node inspect "$EXPECTED_MANAGER" \
    --format '{{.ManagerStatus.Leader}}')

[[ "$MANAGER_STATUS" == "true" ]] \
    || fail "O master nao e o lider do cluster."

echo "[OK] master confirmado como Leader."

# Validar os três workers
for worker in "${EXPECTED_WORKERS[@]}"; do

    ROLE=$(docker node inspect "$worker" \
        --format '{{.Spec.Role}}')

    [[ "$ROLE" == "worker" ]] \
        || fail "$worker nao possui a funcao de worker."

    echo "[OK] $worker confirmado como worker."

done

# Exibir o estado final do cluster
echo
docker node ls

echo
echo "=========================================="
echo "[SUCESSO] Cluster validado com sucesso."
echo "=========================================="
