# Docker Swarm Cluster com Vagrant e VirtualBox

Projeto de infraestrutura como código (IaC) para criação, provisionamento e configuração automatizada de um cluster Docker Swarm em ambiente local, utilizando Vagrant, VirtualBox e Ubuntu Server 24.04 LTS.

Desenvolvido como parte do desafio de projeto da **Jornada DevOps com AWS — Impulso**, na plataforma DIO.

## Objetivos

- Automatizar a criação de quatro máquinas virtuais.
- Configurar endereços IP privados e fixos.
- Automatizar a instalação do Docker Engine.
- Inicializar um cluster Docker Swarm.
- Configurar um manager e três workers.
- Validar o funcionamento do cluster.
- Demonstrar escalabilidade, Routing Mesh e recuperação automática de serviços.
- Verificar a idempotência do provisionamento.

## Tecnologias utilizadas

| Tecnologia | Versão utilizada |
|---|---|
| Ubuntu Server | 24.04 LTS |
| Vagrant | 2.4.9 |
| VirtualBox | 7.2.24 |
| Docker Engine | 29.10.2 |
| Docker Compose | 5.8.1 |
| Apache HTTP Server | 2.4 |
| Bash | Scripts de automação |
| Ruby | Configuração do Vagrantfile |
| PowerShell | Administração pelo host Windows |

As versões apresentadas correspondem ao ambiente utilizado durante os testes.

## Arquitetura

O ambiente é composto por quatro máquinas virtuais conectadas por uma rede privada Host-only, com acesso externo por interfaces NAT.

| Máquina | Função | Endereço IP | RAM | vCPU |
|---|---|---|---:|---:|
| master | Swarm Manager | 192.168.56.20 | 2048 MB | 2 |
| node01 | Swarm Worker | 192.168.56.21 | 1024 MB | 1 |
| node02 | Swarm Worker | 192.168.56.22 | 1024 MB | 1 |
| node03 | Swarm Worker | 192.168.56.23 | 1024 MB | 1 |
| **Total** | | | **5120 MB** | **5** |

### Topologia

```mermaid
flowchart TD
    HOST["Host Windows"]
    VAGRANT["Vagrant + VirtualBox"]
    NETWORK["Rede privada<br/>192.168.56.0/24"]

    HOST --> VAGRANT
    VAGRANT --> NETWORK

    NETWORK --> MASTER["master<br/>192.168.56.20<br/>Manager"]
    NETWORK --> NODE01["node01<br/>192.168.56.21<br/>Worker"]
    NETWORK --> NODE02["node02<br/>192.168.56.22<br/>Worker"]
    NETWORK --> NODE03["node03<br/>192.168.56.23<br/>Worker"]

    MASTER -.-> NODE01
    MASTER -.-> NODE02
    MASTER -.-> NODE03
```

O manager administra o estado do cluster e distribui as tarefas entre os nós disponíveis. Os workers executam as tarefas atribuídas pelo Swarm.

O manager também pode executar contêineres, pois sua disponibilidade está configurada como `Active`.

## Estrutura do projeto

```text
vagrant-docker-swarm-cluster/
├── Vagrantfile
├── .gitignore
├── .gitattributes
├── README.md
├── scripts/
│   ├── install-docker.sh
│   ├── init-manager.sh
│   ├── join-worker.sh
│   └── validate-cluster.sh
└── docs/
    ├── arquitetura.md
    ├── troubleshooting.md
    ├── testes.md
    └── screenshots/
```

## Pré-requisitos

- Computador com virtualização habilitada.
- VirtualBox instalado.
- Vagrant instalado.
- Git instalado.
- Conexão com a internet.
- Disponibilidade de recursos para quatro máquinas virtuais.

### Recursos recomendados para o host

| Recurso | Recomendação |
|---|---|
| Processador | 8 processadores lógicos |
| Memória RAM | 16 GB |
| Armazenamento livre | 40 GB ou mais |
| Arquitetura | AMD64 / x86-64 |

Links oficiais:

- [Vagrant](https://developer.hashicorp.com/vagrant)
- [VirtualBox](https://www.virtualbox.org/)
- [Docker](https://docs.docker.com/)
- [Git](https://git-scm.com/)

## Instalação e execução

### 1. Clonar o repositório

```bash
git clone https://github.com/leosdani-batista/vagrant-docker-swarm-cluster.git
cd vagrant-docker-swarm-cluster
```

### 2. Validar a configuração

```bash
vagrant validate
```

### 3. Criar e provisionar o ambiente

```bash
vagrant up --provider=virtualbox --no-parallel
```

O provisionamento executa automaticamente:

1. Criação das quatro máquinas virtuais.
2. Configuração dos nomes e endereços IP.
3. Instalação do Docker Engine e seus componentes.
4. Inicialização do Docker Swarm no manager.
5. Geração temporária do token de ingresso.
6. Integração dos três workers ao cluster.

A execução sequencial garante que o manager seja provisionado antes dos workers.

### 4. Verificar as máquinas virtuais

```bash
vagrant status
```

Resultado esperado:

```text
master    running (virtualbox)
node01    running (virtualbox)
node02    running (virtualbox)
node03    running (virtualbox)
```

### 5. Validar o cluster

```bash
vagrant ssh master -c "sudo bash /vagrant/scripts/validate-cluster.sh"
```

O script verifica:

- Disponibilidade do Docker.
- Estado do Docker Swarm.
- Existência de quatro nós.
- Estado Ready e Active dos nós.
- Existência de um único manager.
- Identificação do master como Leader.
- Função dos três workers.

### 6. Listar os nós

```bash
vagrant ssh master -c "sudo docker node ls"
```

Resultado obtido durante os testes:

```text
HOSTNAME   STATUS   AVAILABILITY   MANAGER STATUS   ENGINE VERSION
master     Ready    Active         Leader           29.10.2
node01     Ready    Active                          29.10.2
node02     Ready    Active                          29.10.2
node03     Ready    Active                          29.10.2
```

## Scripts de automação

| Script | Responsabilidade |
|---|---|
| `install-docker.sh` | Configura o repositório oficial, instala o Docker e habilita o serviço. |
| `init-manager.sh` | Inicializa o Swarm e disponibiliza temporariamente o token de ingresso. |
| `join-worker.sh` | Integra os workers ao cluster. |
| `validate-cluster.sh` | Verifica a integridade e a configuração do cluster. |

Os scripts de provisionamento identificam nós que já pertencem a um Swarm, evitando uma nova inicialização ou tentativa desnecessária de ingresso.

## Demonstração prática com Apache

Para validar a distribuição de serviços, foi utilizada a imagem oficial do Apache HTTP Server.

### Criar o serviço

```bash
vagrant ssh master -c "sudo docker service create --name web-apache --replicas 4 --replicas-max-per-node 1 --publish 8080:80 httpd:2.4"
```

### Verificar o serviço

```bash
vagrant ssh master -c "sudo docker service ls"
```

```bash
vagrant ssh master -c "sudo docker service ps web-apache"
```

Resultado obtido:

```text
NAME         MODE         REPLICAS               IMAGE       PORTS
web-apache   replicated   4/4 (max 1 per node)   httpd:2.4   *:8080->80/tcp
```

### Acessar a aplicação

| Nó | Endereço | Resultado obtido |
|---|---|---|
| master | http://192.168.56.20:8080 | HTTP 200 |
| node01 | http://192.168.56.21:8080 | HTTP 200 |
| node02 | http://192.168.56.22:8080 | HTTP 200 |
| node03 | http://192.168.56.23:8080 | HTTP 200 |

A página padrão do Apache pode ser acessada pelo navegador do host.

### Teste automatizado de acesso HTTP

Executar no PowerShell:

```powershell
20..23 | ForEach-Object {
    $url = "http://192.168.56.${_}:8080"

    try {
        $response = Invoke-WebRequest `
            -Uri $url `
            -UseBasicParsing `
            -TimeoutSec 10

        [PSCustomObject]@{
            URL = $url
            HTTP = $response.StatusCode
            Estado = "OK"
        }
    }
    catch {
        [PSCustomObject]@{
            URL = $url
            HTTP = "-"
            Estado = "ERRO"
        }
    }
}
```

## Escalabilidade e Routing Mesh

O serviço foi reduzido de quatro para duas réplicas:

```bash
vagrant ssh master -c "sudo docker service scale web-apache=2"
```

Após o escalonamento, as réplicas permaneceram em `master` e `node01`.

| Nó | Réplica local | Resposta HTTP |
|---|---|---|
| master | Sim | 200 |
| node01 | Sim | 200 |
| node02 | Não | 200 |
| node03 | Não | 200 |

O resultado demonstra o funcionamento do Routing Mesh, permitindo o acesso ao serviço por qualquer nó ativo, mesmo quando não existe uma réplica local.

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

## Recuperação automática de serviços

Para simular a indisponibilidade de um worker que executava uma réplica do Apache, foi realizado o desligamento controlado de `node01`.

```bash
vagrant halt node01
```

O manager identificou o nó como `Down` e criou automaticamente uma tarefa de substituição em `node02`.

| Nó | Antes do desligamento | Após a recuperação |
|---|---|---|
| master | Apache ativo | Apache ativo |
| node01 | Apache ativo | Down |
| node02 | Sem réplica | Nova réplica Apache |
| node03 | Sem réplica | Sem réplica |

Após a recuperação, os três nós disponíveis responderam com HTTP 200.

### Reativar o worker

```bash
vagrant up node01 --no-provision
```

O worker retornou ao estado `Ready / Active`, preservando seu identificador original.

### Restaurar quatro réplicas

```bash
vagrant ssh master -c "sudo docker service scale web-apache=4"
```

O serviço voltou a executar uma réplica em cada nó.

## Idempotência do provisionamento

O provisionamento foi executado novamente nas quatro máquinas virtuais:

```bash
vagrant provision master
vagrant provision node01
vagrant provision node02
vagrant provision node03
```

Resultados obtidos:

```text
NodosPreservados ServiçoPreservado
---------------- ------------------
            True               True
```

A comparação dos identificadores antes e depois do provisionamento confirmou:

- Preservação dos quatro nós.
- Preservação do serviço Apache.
- Ausência de duplicação de nós.
- Manutenção da configuração do Swarm.
- Quatro réplicas operacionais após o provisionamento.
- Aprovação do script de validação.

## Segurança

O projeto utiliza as seguintes medidas:

- Rede privada para comunicação entre os nós.
- Repositório oficial do Docker com verificação de assinatura.
- Token de ingresso armazenado temporariamente no diretório `.swarm/`.
- Exclusão de arquivos temporários e credenciais pelo `.gitignore`.
- Rotação do token após a integração dos workers.
- Remoção do arquivo temporário após o provisionamento.

Para rotacionar o token sem exibi-lo no terminal:

```bash
vagrant ssh master -c "sudo docker swarm join-token --rotate worker >/dev/null"
```

No PowerShell, após confirmar o sucesso do comando:

```powershell
if (Test-Path .\.swarm) {
    Remove-Item .\.swarm -Recurse -Force
}

Test-Path .\.swarm
```

O resultado esperado é `False`.

A rotação do token não desconecta os workers que já fazem parte do cluster.

## Gerenciamento do ambiente

| Operação | Comando |
|---|---|
| Iniciar o ambiente | `vagrant up --no-parallel` |
| Consultar estado | `vagrant status` |
| Acessar o manager | `vagrant ssh master` |
| Acessar um worker | `vagrant ssh node01` |
| Desligar as máquinas | `vagrant halt` |
| Reiniciar as máquinas | `vagrant reload` |
| Reexecutar o provisionamento | `vagrant provision` |
| Destruir o ambiente | `vagrant destroy -f` |

**Atenção:** o comando `vagrant destroy -f` remove as máquinas virtuais e os dados armazenados nelas.

### Remover somente o serviço de demonstração

```bash
vagrant ssh master -c "sudo docker service rm web-apache"
```

Essa operação não remove o cluster Docker Swarm.

## Resultados dos testes

As validações foram realizadas em 24 de dezembro de 2026.

| Indicador | Resultado |
|---|---|
| Máquinas virtuais provisionadas | 4/4 |
| Managers | 1/1 |
| Workers | 3/3 |
| Endereços IP validados | 4/4 |
| Réplicas Apache | 4/4 |
| Acesso HTTP inicial | 4/4 |
| Routing Mesh | Aprovado |
| Escalabilidade | Aprovado |
| Recuperação automática de tarefas | Aprovado |
| Reintegração de worker | Aprovado |
| Idempotência | Aprovado |
| **Testes técnicos previstos** | **18/18** |


## Evidências do laboratório

### Validação do cluster

![Validação dos quatro nós](docs/screenshots/01-cluster-validation.png)

### Distribuição das réplicas

![Distribuição das quatro réplicas Apache](docs/screenshots/02-apache-replicas.png)

### Aplicação em funcionamento

![Apache HTTP Server](docs/screenshots/04-apache-browser.png)

### Evidências complementares

- [Routing Mesh com duas réplicas](docs/screenshots/03-routing-mesh-two-replicas.png)
- [Recuperação automática após indisponibilidade de um worker](docs/screenshots/05-worker-failure-recovery.png)
- [Validação HTTP dos quatro nós](docs/screenshots/06-http-validation.png)


## Limitações e melhorias futuras

Este projeto foi desenvolvido para fins educacionais e execução em ambiente local.

- A existência de um único manager representa um ponto único de falha do plano de controle.
- As versões dos pacotes Docker não estão fixadas no script de instalação.
- O token temporário utiliza uma pasta compartilhada entre o host e as máquinas virtuais.
- A inclusão do usuário `vagrant` no grupo `docker` concede privilégios equivalentes aos de root.
- Os scripts identificam nós que já pertencem a um Swarm, mas não verificam integralmente se pertencem ao cluster esperado.
- O teste de recuperação não mede o tempo exato de indisponibilidade nem comprova continuidade sem interrupções.

Possíveis evoluções incluem a implementação de múltiplos managers, gerenciamento seguro de credenciais, monitoramento, controle de