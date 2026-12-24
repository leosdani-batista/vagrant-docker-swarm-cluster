# Troubleshooting — Docker Swarm com Vagrant

Este documento reúne procedimentos para diagnosticar e solucionar problemas relacionados ao provisionamento, à comunicação entre os nós e à execução dos serviços.

## 1. Diagnóstico inicial

Execute os seguintes comandos no diretório do projeto:

```bash
vagrant validate
vagrant status
vagrant ssh master -c "sudo docker node ls"
vagrant ssh master -c "sudo docker service ls"
```

Para realizar uma validação completa do cluster:

```bash
vagrant ssh master -c "sudo bash /vagrant/scripts/validate-cluster.sh"
```

## 2. Problemas durante o provisionamento

### Máquina virtual não encontrada

**Erro observado:**

```text
The machine with the name 'node04' was not found configured for this Vagrant environment.
```

**Causa:** tentativa de provisionar uma máquina que não existe no `Vagrantfile`.

**Solução:** consultar as máquinas disponíveis:

```bash
vagrant status
```

Os nomes válidos neste projeto são `master`, `node01`, `node02` e `node03`.

### Falha na instalação do Docker

**Possíveis causas:** ausência de conexão com a internet, problemas no repositório APT ou falha na configuração da chave de assinatura.

Acesse o nó afetado:

```bash
vagrant ssh node01
```

Execute:

```bash
sudo apt-get update
sudo systemctl status docker
sudo journalctl -u docker -n 50 --no-pager
```

Após identificar e corrigir o problema, saia da máquina virtual e execute novamente:

```bash
vagrant provision node01
```

## 3. Problemas de comunicação entre os nós

Verifique os endereços IP das interfaces:

```bash
vagrant ssh master -c "ip -4 -br addr"
vagrant ssh node01 -c "ip -4 -br addr"
```

Teste a comunicação entre o worker e o manager:

```bash
vagrant ssh node01 -c "ping -c 4 192.168.56.20"
```

Verifique as portas necessárias ao Swarm:

| Porta | Protocolo | Finalidade |
|---|---|---|
| 2377 | TCP | Comunicação com o manager |
| 7946 | TCP/UDP | Comunicação entre os nós |
| 4789 | UDP | Redes overlay |

Confirme que as máquinas utilizam os endereços privados definidos no `Vagrantfile` e que não existem conflitos de rede ou bloqueios de firewall.

## 4. Worker não ingressa no cluster

**Possíveis causas:**

- Manager indisponível.
- Token inexistente ou inválido.
- Falha de comunicação pela rede privada.
- Worker associado a outro cluster.

Verifique o estado do manager:

```bash
vagrant ssh master -c "sudo docker node ls"
```

No PowerShell, verifique a existência do arquivo temporário sem exibir seu conteúdo:

```powershell
Test-Path .\.swarm\worker.token
```

Caso seja necessário disponibilizar novamente o token:

```bash
vagrant provision master
vagrant provision node01
```

Substitua `node01` pelo worker afetado.

Se o worker já pertencer a outro Swarm, investigue sua associação antes de executar qualquer comando de remoção.

## 5. Nó em estado Down

**Cenário observado:** durante o teste de recuperação, `node01` foi desligado e identificado pelo manager como `Down`.

Verifique o estado das máquinas:

```bash
vagrant status
vagrant ssh master -c "sudo docker node ls"
```

Para reativar uma máquina existente:

```bash
vagrant up node01 --no-provision
```

Após a inicialização, confirme que o nó retornou ao estado `Ready / Active`.

O Swarm pode criar tarefas de substituição em outros nós enquanto um worker estiver indisponível.

## 6. Serviço com réplicas pendentes

Consulte o estado do serviço e o histórico das tarefas:

```bash
vagrant ssh master -c "sudo docker service ls"
vagrant ssh master -c "sudo docker service ps --no-trunc web-apache"
```

**Possíveis causas:**

- Recursos insuficientes.
- Falha no download da imagem.
- Nós indisponíveis.
- Restrições de agendamento.

O serviço Apache deste projeto possui o limite de uma réplica por nó. Portanto, quatro réplicas exigem quatro nós disponíveis.

Caso existam apenas três nós operacionais, é possível ajustar temporariamente a quantidade de réplicas:

```bash
vagrant ssh master -c "sudo docker service scale web-apache=3"
```

## 7. Serviço Apache inacessível

Verifique se o serviço está ativo e se a porta foi publicada:

```bash
vagrant ssh master -c "sudo docker service ls"
vagrant ssh master -c "sudo docker service inspect --pretty web-apache"
```

No PowerShell, teste a conectividade:

```powershell
Test-NetConnection 192.168.56.20 -Port 8080
```

Teste a resposta HTTP:

```powershell
Invoke-WebRequest -Uri http://192.168.56.20:8080 -UseBasicParsing
```

O resultado esperado é HTTP 200.

O Routing Mesh permite acessar o serviço por qualquer nó operacional, mesmo sem uma réplica local. Entretanto, uma máquina virtual desligada não responderá às solicitações.

## 8. Problemas com argumentos no PowerShell

**Erro observado:** comandos com aspas aninhadas foram interpretados incorretamente pelo Vagrant.

Para evitar esse problema, utilize expressões de formatação simples:

```powershell
foreach ($node in @("master", "node01", "node02", "node03")) {
    Write-Host "`nServidor: $node"
    vagrant ssh master -c "sudo docker node inspect $node --format={{.Status.Addr}}"
}
```

Esse procedimento foi utilizado com sucesso para validar os endereços IP registrados no Swarm.

## 9. Limpeza do token temporário

Após o provisionamento ou a integração de novos workers, rotacione o token:

```powershell
vagrant ssh master -c "sudo docker swarm join-token --rotate worker >/dev/null"

if ($LASTEXITCODE -eq 0) {
    if (Test-Path .\.swarm) {
        Remove-Item .\.swarm -Recurse -Force
    }
}
```

Verifique a remoção:

```powershell
Test-Path .\.swarm
```

O resultado esperado é `False`.

Nunca publique tokens de ingresso, chaves privadas ou arquivos de credenciais no GitHub.

## 10. Boas práticas

- Verificar o estado do ambiente antes de realizar alterações.
- Utilizar os logs para identificar a causa dos problemas.
- Executar o provisionamento sequencialmente.
- Evitar reinicializar um cluster que já está operacional.
- Preservar os dados e as máquinas virtuais durante o diagnóstico.
- Executar o script de validação após qualquer correção.

O comando `vagrant destroy -f` deve ser utilizado somente quando houver intenção de remover completamente o ambiente virtual.

## Documentação relacionada

- [README principal](../README.md)
- [Arquitetura](arquitetura.md)
- [Relatório de testes](testes.md)

---

**Autor:** Leosdani Batista  
**Formação:** Jornada DevOps com AWS — Impulso | DIO