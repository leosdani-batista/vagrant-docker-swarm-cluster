# Relatório de Testes — Docker Swarm com Vagrant

## 1. Objetivo

Validar o provisionamento automatizado da infraestrutura, a configuração do Docker Swarm, a distribuição de serviços, a escalabilidade e a recuperação automática de tarefas.

**Data dos testes:** 24/12/2026.

## 2. Ambiente de testes

| Componente | Configuração |
|---|---|
| Host | Windows |
| Vagrant | 2.4.9 |
| VirtualBox | 7.2.24 |
| Sistema operacional | Ubuntu Server 24.04 LTS |
| Docker Engine | 29.10.2 |
| Docker Compose | 5.8.1 |
| Cluster | 1 manager e 3 workers |
| Rede privada | 192.168.56.0/24 |
| Aplicação | Apache HTTP Server 2.4 |

## 3. Registro de testes

| ID | Teste | Resultado observado | Status |
|---|---|---|---|
| T01 | Criação das máquinas virtuais | 4 máquinas operacionais | Aprovado |
| T02 | Instalação automatizada do Docker | Docker instalado nos 4 nós | Aprovado |
| T03 | Inicialização do manager | master configurado como Leader | Aprovado |
| T04 | Integração dos workers | 3 workers registrados | Aprovado |
| T05 | Validação dos nomes e funções | Nomes e funções corretos | Aprovado |
| T06 | Disponibilidade dos nós | 4 nós Ready / Active | Aprovado |
| T07 | Versões do Docker | Versão 29.10.2 nos 4 nós | Aprovado |
| T08 | Rotação do token inicial | Token rotacionado | Aprovado |
| T09 | Remoção do token inicial | Diretório temporário removido | Aprovado |
| T10 | Endereçamento IP | 4 endereços corretos | Aprovado |
| T11 | Interfaces de rede | NAT e Host-only configuradas | Aprovado |
| T12 | Implantação do Apache | Serviço com 4/4 réplicas | Aprovado |
| T13 | Distribuição de tarefas | Uma réplica por nó | Aprovado |
| T14 | Acesso HTTP | HTTP 200 nos 4 nós | Aprovado |
| T15 | Routing Mesh | HTTP 200 em nós sem réplica local | Aprovado |
| T16 | Escalabilidade | Redução para 2 e retorno para 4 réplicas | Aprovado |
| T17 | Recuperação de worker | Substituição automática de tarefa e reintegração do nó | Aprovado |
| T18 | Idempotência | Identificadores dos nós e do serviço preservados | Aprovado |

## 4. Validação do cluster

Comando utilizado:

```bash
vagrant ssh master -c "sudo bash /vagrant/scripts/validate-cluster.sh"
```

Resultado obtido:

```text
HOSTNAME   STATUS   AVAILABILITY   MANAGER STATUS   ENGINE VERSION
master     Ready    Active         Leader           29.10.2
node01     Ready    Active                          29.10.2
node02     Ready    Active                          29.10.2
node03     Ready    Active                          29.10.2

[SUCESSO] Cluster validado com sucesso.
```

Todos os nós apresentaram os nomes, endereços IP e funções esperados.

## 5. Escalabilidade e Routing Mesh

O serviço Apache foi implantado inicialmente com quatro réplicas, limitadas a uma por nó.

Posteriormente, o serviço foi reduzido para duas réplicas.

```bash
vagrant ssh master -c "sudo docker service scale web-apache=2"
```

| Nó | IP | Réplica local | HTTP |
|---|---|---|---|
| master | 192.168.56.20 | Sim | 200 |
| node01 | 192.168.56.21 | Sim | 200 |
| node02 | 192.168.56.22 | Não | 200 |
| node03 | 192.168.56.23 | Não | 200 |

O acesso pelos nós sem réplicas locais confirmou o funcionamento do Routing Mesh.

## 6. Recuperação automática

O worker `node01` foi desligado de maneira controlada:

```bash
vagrant halt node01
```

O Docker Swarm identificou o nó como `Down` e criou uma tarefa de substituição em `node02`.

| Tarefa | Identificador | Nó |
|---|---|---|
| Original | 79sggnqjprk8 | master |
| Substituída | xqjv4vt1qbpz | node01 |
| Nova | s8rc176li9jr | node02 |

Após a recuperação:

| Nó | Estado | HTTP |
|---|---|---|
| master | Ready | 200 |
| node01 | Down | Sem conexão |
| node02 | Ready | 200 |
| node03 | Ready | 200 |

O worker foi posteriormente reativado, preservando seu identificador original. O serviço retornou à configuração de quatro réplicas.

## 7. Idempotência do provisionamento

Os scripts de provisionamento foram executados novamente nas quatro máquinas virtuais.

```bash
vagrant provision master
vagrant provision node01
vagrant provision node02
vagrant provision node03
```

A comparação dos identificadores antes e depois do procedimento apresentou:

```text
NodosPreservados ServiçoPreservado
---------------- ------------------
            True               True
```

O serviço Apache permaneceu registrado com o identificador:

```text
nji5livntbsjd06xlawqkzi