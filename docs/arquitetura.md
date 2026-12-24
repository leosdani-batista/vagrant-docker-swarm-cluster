# Arquitetura do Cluster Docker Swarm

## 1. Visão geral

O projeto utiliza infraestrutura como código (IaC) para provisionar um cluster Docker Swarm local, composto por um manager e três workers, utilizando Vagrant, VirtualBox e Ubuntu Server 24.04 LTS.

A infraestrutura é definida no `Vagrantfile`, enquanto scripts Bash automatizam a instalação do Docker, a configuração do Swarm e a integração dos nós.

## 2. Infraestrutura virtual

Todas as máquinas utilizam a box `bento/ubuntu-24.04`, versão `202510.26.0`.

| Nó | Função | Endereço IP | RAM | vCPU |
|---|---|---|---:|---:|
| master | Manager | 192.168.56.20 | 2048 MB | 2 |
| node01 | Worker | 192.168.56.21 | 1024 MB | 1 |
| node02 | Worker | 192.168.56.22 | 1024 MB | 1 |
| node03 | Worker | 192.168.56.23 | 1024 MB | 1 |
| **Total** | | | **5120 MB** | **5** |

### Topologia

```mermaid
flowchart TD
    HOST["Windows Host"]
    VB["Vagrant + VirtualBox"]
    NET["Rede Host-only - 192.168.56.0/24"]

    HOST --> VB --> NET

    NET --> M["master<br/>192.168.56.20<br/>Manager"]
    NET --> W1["node01<br/>192.168.56.21<br/>Worker"]
    NET --> W2["node02<br/>192.168.56.22<br/>Worker"]
    NET --> W3["node03<br/>192.168.56.23<br/>Worker"]

    M -.-> W1
    M -.-> W2
    M -.-> W3

    classDef manager fill:#dbeafe,stroke:#2563eb,color:#172554
    classDef worker fill:#dcfce7,stroke:#16a34a,color:#14532d

    class M manager
    class W1,W2,W3 worker
```

## 3. Configuração de rede

Cada máquina virtual possui uma interface NAT para acesso à internet e uma interface Host-only para comunicação privada.

| Interface | Finalidade |
|---|---|
| eth0 | Acesso externo por NAT |
| eth1 | Comunicação privada entre os nós |
| docker0 | Rede bridge padrão do Docker |
| docker_gwbridge | Integração das redes overlay com o host |

### Portas utilizadas

| Porta | Protocolo | Finalidade |
|---|---|---|
| 22 | TCP | SSH |
| 2377 | TCP | Gerenciamento do Swarm |
| 7946 | TCP/UDP | Comunicação entre os nós |
| 4789 | UDP | Redes overlay |
| 8080 | TCP | Acesso ao serviço Apache |
| 80 | TCP | Porta interna do Apache |

O Docker Swarm utiliza os endereços privados da interface `eth1` para comunicação entre os nós.

## 4. Provisionamento automatizado

O Vagrant executa os scripts de provisionamento de forma sequencial, iniciando pelo manager.

| Script | Responsabilidade |
|---|---|
| `install-docker.sh` | Instala e configura o Docker Engine. |
| `init-manager.sh` | Inicializa o Swarm e disponibiliza o token temporário. |
| `join-worker.sh` | Integra os workers ao cluster. |
| `validate-cluster.sh` | Valida os nós, funções e estados do cluster. |

O script de validação é executado após o provisionamento das quatro máquinas.

Os scripts verificam o estado existente do Swarm, evitando reinicializações e ingressos desnecessários. A preservação dos identificadores dos nós e do serviço Apache foi confirmada durante o teste de idempotência.

## 5. Orquestração e Routing Mesh

O manager mantém o estado desejado do cluster e distribui as tarefas entre os nós disponíveis.

O serviço Apache foi utilizado para validar a arquitetura:

| Propriedade | Configuração |
|---|---|
| Serviço | web-apache |
| Imagem | httpd:2.4 |
| Réplicas iniciais | 4 |
| Máximo de réplicas por nó | 1 |
| Porta publicada | 8080:80 |
| Modo de publicação | Ingress |

Durante o teste de escalabilidade, o serviço foi reduzido para duas réplicas, mantendo o acesso HTTP pelos quatro nós.

```mermaid
flowchart TD
    CLIENT["Cliente HTTP"]

    CLIENT --> M["master:8080"]
    CLIENT --> N1["node01:8080"]
    CLIENT --> N2["node02:8080"]
    CLIENT --> N3["node03:8080"]

    M --> INGRESS["Routing Mesh / Ingress"]
    N1 --> INGRESS
    N2 --> INGRESS
    N3 --> INGRESS

    INGRESS --> A1["Apache - master"]
    INGRESS --> A2["Apache - node01"]
```

O Routing Mesh permite acessar o serviço por qualquer nó ativo, mesmo sem uma réplica local.

## 6. Recuperação automática

Durante o desligamento controlado de `node01`, o Docker Swarm criou automaticamente uma tarefa de substituição em `node02`.

| Nó | Antes | Após a recuperação |
|---|---|---|
| master | Apache ativo | Apache ativo |
| node01 | Apache ativo | Down |
| node02 | Sem réplica | Nova réplica |
| node03 | Sem réplica | Sem réplica |

Os três nós disponíveis responderam com HTTP 200 após a recuperação.

Posteriormente, `node01` foi reativado e o serviço voltou a executar quatro réplicas.

## 7. Segurança e limitações

O ambiente utiliza uma rede privada, pacotes provenientes do repositório oficial do Docker e autenticação nativa do Swarm.

O token de ingresso é armazenado temporariamente em `.swarm/worker.token`. O diretório é excluído do Git e o procedimento de segurança prevê a rotação do token e a remoção do arquivo após o provisionamento.

### Limitações

- Um único manager, sem redundância do plano de controle.
- Todas as máquinas dependem do mesmo host físico.
- Versões dos pacotes Docker não fixadas.
- Token temporário armazenado em pasta compartilhada.
- Usuário `vagrant` com privilégios equivalentes aos de root por meio do grupo `docker`.
- Ausência de monitoramento contínuo e armazenamento distribuído.
- Validação parcial da associação de nós a um Swarm existente.

A recuperação automática foi demonstrada, mas o tempo exato de recuperação e a continuidade sem interrupções não foram mensurados.

O ambiente destina-se ao aprendizado e não foi projetado para produção.

## 8. Documentação relacionada

- [README principal](../README.md)
- [Troubleshooting](troubleshooting.md)
- [Relatório de testes](testes.md)
- [Evidências do laboratório](screenshots/)

---

**Autor:** Leosdani Batista  
**Formação:** Jornada DevOps com AWS — Impulso | DIO