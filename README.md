# ToggleMaster - Quick Start Guide

## 🚀 Iniciar Localmente (5 minutos)

```bash
# 1. Clonar repositórios
mkdir togglemaster && cd togglemaster
git clone https://github.com/FIAP-TCs/{auth,flag,targeting,evaluation,analytics}-service.git

# 2. Iniciar com Docker Compose
docker-compose up -d

# 3. Aguardar 30 segundos e testar
curl http://localhost:8001/health

# 4. Executar testes
./run-tests.sh
```

## ☸️ Deploy no AKS (Resumo)

```bash
# 1. Provisionar cluster no Portal Azure
# 2. Conectar ao cluster
az aks get-credentials --resource-group rg-name --name aks-name

# 3. Instalar KEDA
./install-keda.sh

# 4. Fazer deploy
./deploy-aks.sh

# 5. Verificar status
kubectl get pods -n togglemaster
```

## 📊 Testar Escalabilidade

```bash
# Terminal 1: Monitorar HPA
kubectl get hpa -n togglemaster -w

# Terminal 2: Executar teste de carga
./load-test.sh aks 120

# Observe as réplicas aumentando!
```

## 📝 Estrutura de Arquivos

| Arquivo | Descrição |
|---------|-----------|
| `docker-compose.yml` | Configuração para rodar localmente |
| `*.Dockerfile` | Dockerfiles otimizados para cada serviço |
| `01-namespace-rbac.yaml` | Namespace e RBAC |
| `02-secrets.yaml` | Secrets (credenciais) |
| `03-configmaps.yaml` | ConfigMaps (configurações) |
| `04-08-*.yaml` | Deployments dos 5 microsserviços |
| `09-ingress.yaml` | Ingress e TLS |
| `10-databases-postgres.yaml` | PostgreSQL |
| `11-redis.yaml` | Redis Cache |
| `deploy-aks.sh` | Script de deploy completo |
| `install-keda.sh` | Instalar KEDA |
| `run-tests.sh` | Testes automatizados |
| `load-test.sh` | Teste de carga |

## 🎯 Checklist de Demonstração

- [ ] Docker Compose: `docker-compose ps` (9 containers)
- [ ] Health checks: `curl http://localhost:8001/health`
- [ ] Criar API Key e testar endpoints
- [ ] AKS: `kubectl get pods -n togglemaster`
- [ ] HPA: `kubectl get hpa -n togglemaster -w`
- [ ] Teste de carga com HPA escalando
- [ ] KEDA para analytics-service
- [ ] Explicar RDS vs Redis vs DynamoDB

## 🔗 Endpoints Principais

| Serviço | URL | Porta |
|---------|-----|-------|
| Auth Service | http://localhost:8001 | 8001 |
| Flag Service | http://localhost:8002 | 8002 |
| Targeting Service | http://localhost:8003 | 8003 |
| Evaluation Service | http://localhost:8004 | 8004 |
| Analytics Service | http://localhost:8005 | 8005 |

## 💾 Bancos de Dados

| Database | Host | Porta | User |
|----------|------|-------|------|
| PostgreSQL Auth | localhost | 5432 | postgres:postgres123 |
| PostgreSQL Flags | localhost | 5433 | postgres:postgres123 |
| PostgreSQL Targeting | localhost | 5434 | postgres:postgres123 |
| Redis | localhost | 6379 | (sem senha) |
| DynamoDB Local | localhost | 8000 | - |

## 🐛 Troubleshooting

```bash
# Ver logs de um serviço
docker-compose logs -f evaluation-service

# Entrar em um container
docker-compose exec flag-service sh

# Limpar tudo
docker-compose down -v
```

## 📚 Para Mais Detalhes

Veja o arquivo completo: `DEPLOYMENT_GUIDE.md`

---

**Pronto para demonstrar! 🎬**
