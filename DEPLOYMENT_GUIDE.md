# ToggleMaster - Tech Challenge Fase 2
## Guia Completo de Entrega

---

## 📋 Índice
1. [Visão Geral](#visão-geral)
2. [Pré-requisitos](#pré-requisitos)
3. [Execução Local com Docker Compose](#execução-local-com-docker-compose)
4. [Deployment no AKS (Azure Kubernetes Service)](#deployment-no-aks)
5. [Testes e Validação](#testes-e-validação)
6. [Monitoramento e Escalabilidade](#monitoramento-e-escalabilidade)
7. [Estrutura dos Artefatos](#estrutura-dos-artefatos)
8. [Checklist de Demonstração](#checklist-de-demonstração)

---

## 🎯 Visão Geral

O **ToggleMaster** é uma plataforma de **Feature Flags** distribuída em microsserviços, desenvolvida para ser escalável, resiliente e performática. Este documento descreve como executar e demonstrar o projeto.

### Arquitetura

```
┌─────────────────────────────────────────────────────────────────┐
│                    NGINX Ingress Controller                     │
│                   (Load Balancer/TLS Termination)              │
└────────────────────────────┬────────────────────────────────────┘
                             │
        ┌────────┬──────────┬┴──────────┬──────────┬────────┐
        │         │          │          │          │        │
    ┌───▼──┐  ┌──▼──┐  ┌───▼──┐  ┌──▼──┐  ┌───▼──┐ │
    │ AUTH │  │FLAG │  │TARGET│  │EVAL │  │ANALYT│ │
    │ SVC  │  │ SVC │  │ SVC  │  │ SVC │  │ SVC  │ │
    └───┬──┘  └──┬──┘  └───┬──┘  └──┬──┘  └───┬──┘ │
        │        │         │        │         │    │
    ┌───▼──┐  ┌──▼──┐  ┌───▼──┐  ┌──▼──┐  ┌──▼──┐
    │ PG   │  │ PG  │  │ PG   │  │Redis│  │SQS/ │
    │Auth │  │Flags│  │Target│  │     │  │DDB  │
    └──────┘  └─────┘  └──────┘  └─────┘  └─────┘

Legenda:
- AUTH SVC: Serviço de Autenticação (Go)
- FLAG SVC: Serviço de Flags (Python)
- TARGET SVC: Serviço de Targeting (Python)
- EVAL SVC: Serviço de Avaliação (Go) - Hot Path
- ANALYT SVC: Serviço de Analytics (Python) - Worker
```

---

## 📦 Pré-requisitos

### Para Execução Local
- **Docker**: v20.10+
- **Docker Compose**: v2.0+
- **Git**: Para clonar repositórios
- **curl/Postman**: Para testar endpoints

### Para Deployment no AKS
- **Azure CLI**: Configurado e autenticado
- **kubectl**: v1.27+
- **Helm**: v3.0+
- **Conta Azure**: Com permissões para criar recursos AKS
- **Azure Container Registry**: Para armazenar imagens Docker

### Ferramentas Opcionais
- **hey**: Para testes de carga (`go install github.com/rakyll/hey@latest`)
- **Apache Bench**: Para testes de carga (`apt-get install apache2-utils`)
- **Visual Studio Code**: Com extensões para Kubernetes

---

## 🐳 Execução Local com Docker Compose

### Passo 1: Clonar e Preparar Repositórios

```bash
# Criar diretório do projeto
mkdir -p ~/togglemaster && cd ~/togglemaster

# Clonar repositórios dos microsserviços
git clone https://github.com/FIAP-TCs/auth-service.git
git clone https://github.com/FIAP-TCs/flag-service.git
git clone https://github.com/FIAP-TCs/targeting-service.git
git clone https://github.com/FIAP-TCs/evaluation-service.git
git clone https://github.com/FIAP-TCs/analytics-service.git

# Copiar docker-compose e Dockerfiles
# (Todos fornecidos neste pacote)
```

### Passo 2: Preparar Arquivos .env para Desenvolvimento Local

**auth-service/.env**
```bash
DATABASE_URL="postgres://postgres:postgres123@postgres-auth:5432/auth_db"
PORT="8001"
MASTER_KEY="admin-secreto-123"
```

**flag-service/.env**
```bash
DATABASE_URL="postgres://postgres:postgres123@postgres-flag:5432/flags_db"
PORT="8002"
AUTH_SERVICE_URL="http://auth-service:8001"
PYTHONUNBUFFERED="1"
```

**targeting-service/.env**
```bash
DATABASE_URL="postgres://postgres:postgres123@postgres-targeting:5432/targeting_db"
PORT="8003"
AUTH_SERVICE_URL="http://auth-service:8001"
PYTHONUNBUFFERED="1"
```

**evaluation-service/.env**
```bash
PORT="8004"
REDIS_URL="redis://redis:6379"
FLAG_SERVICE_URL="http://flag-service:8002"
TARGETING_SERVICE_URL="http://targeting-service:8003"
SERVICE_API_KEY="tm_key_local_development"
AWS_SQS_URL=""
AWS_REGION="us-east-1"
```

**analytics-service/.env**
```bash
PORT="8005"
AWS_SQS_URL=""
AWS_DYNAMODB_TABLE="ToggleMasterAnalytics"
AWS_REGION="us-east-1"
PYTHONUNBUFFERED="1"
```

### Passo 3: Iniciar Docker Compose

```bash
# Usar o script fornecido (recomendado)
chmod +x local-dev.sh
./local-dev.sh

# Ou usar Docker Compose diretamente
docker-compose up -d

# Aguardar que tudo esteja pronto
sleep 30

# Verificar status
docker-compose ps
```

### Passo 4: Validar Execução

```bash
# Testar saúde de cada serviço
curl http://localhost:8001/health  # Auth
curl http://localhost:8002/health  # Flag
curl http://localhost:8003/health  # Targeting
curl http://localhost:8004/health  # Evaluation
curl http://localhost:8005/health  # Analytics

# Todos devem retornar: {"status":"ok"}
```

---

## ☸️ Deployment no AKS (Azure Kubernetes Service)

### Passo 1: Provisionar Cluster AKS via Portal Azure

**No Portal Azure:**

1. **Criar Cluster AKS**
   - Vá para "Kubernetes Services"
   - Clique em "Create"
   - Preencha:
     - **Subscription**: Sua subscription
     - **Resource Group**: Crie um novo (ex: `rg-togglemaster`)
     - **Cluster Name**: `togglemaster-aks`
     - **Region**: `East US` ou sua região
     - **Kubernetes Version**: `1.27` ou mais recente
     - **Node Count**: 2-3
     - **VM Size**: `Standard_B2s` (para começar)

2. **Configurar Networking**
   - Network: Criar nova vnet
   - Pod Subnet: `10.240.0.0/16`
   - Service Subnet: `10.1.0.0/16`

3. **Adicionar Node Pool** (opcional)
   - Criar um para "System Pods"
   - Criar outro para "Application Pods"

4. **Container Registry**
   - Crie um **Azure Container Registry** (ACR)
   - Nome: `youracrname.azurecr.io`

5. **Clicar "Review + Create"**
   - Aguardar deployment (10-15 minutos)

### Passo 2: Conectar ao Cluster via Azure CLI

```bash
# Fazer login no Azure
az login

# Listar clusters disponíveis
az aks list --output table

# Configurar kubectl para acessar o cluster
az aks get-credentials \
  --resource-group rg-togglemaster \
  --name togglemaster-aks

# Verificar conexão
kubectl cluster-info
kubectl get nodes
```

### Passo 3: Preparar Imagens Docker no ACR

```bash
# Fazer login no ACR
az acr login --name youracrname

# Construir e fazer push das imagens
# Para cada serviço:

cd auth-service
docker build -t youracrname.azurecr.io/auth-service:latest -f ../auth-service.Dockerfile .
docker push youracrname.azurecr.io/auth-service:latest

cd ../flag-service
docker build -t youracrname.azurecr.io/flag-service:latest -f ../flag-service.Dockerfile .
docker push youracrname.azurecr.io/flag-service:latest

# (Repetir para targeting-service, evaluation-service, analytics-service)

# Verificar imagens no ACR
az acr repository list --name youracrname
```

### Passo 4: Configurar Acesso do AKS ao ACR

```bash
# Permitir que o cluster puxe imagens do ACR
az aks update \
  --name togglemaster-aks \
  --resource-group rg-togglemaster \
  --attach-acr youracrname
```

### Passo 5: Instalar KEDA

```bash
# Executar script de instalação KEDA
chmod +x install-keda.sh
./install-keda.sh

# Ou fazer manualmente com Helm:
helm repo add kedacore https://kedacore.github.io/charts
helm repo update
helm install keda kedacore/keda --namespace keda --create-namespace

# Verificar instalação
kubectl get pods -n keda
```

### Passo 6: Instalar Nginx Ingress Controller

```bash
# Usar Helm para instalar
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

helm install nginx-ingress ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  --create-namespace \
  --set controller.service.type=LoadBalancer

# Aguardar External IP
kubectl get svc -n ingress-nginx -w

# Copiar o External IP (você usará para DNS)
```

### Passo 7: Instalar Cert-Manager (para HTTPS)

```bash
# Adicionar repositório Jetstack
helm repo add jetstack https://charts.jetstack.io
helm repo update

# Instalar cert-manager
helm install cert-manager jetstack/cert-manager \
  --namespace cert-manager \
  --create-namespace \
  --set installCRDs=true

# Verificar
kubectl get pods -n cert-manager
```

### Passo 8: Atualizar Manifestos Kubernetes

Antes de fazer deploy, atualize os arquivos:

1. **Substitua ACR_NAME** em todos os manifestos:
```bash
sed -i 's/YOUR_ACR_NAME/youracrname/g' *.yaml
```

2. **Configure DNS** no Ingress (optional):
   - Se tem domínio: atualize `togglemaster.example.com`
   - Caso contrário, use o IP externo do LoadBalancer

3. **Configure AWS Credentials** (para SQS/DynamoDB):
   - Edite `02-secrets.yaml`
   - Preencha com credenciais reais da AWS

### Passo 9: Fazer Deploy dos Manifestos

```bash
# Usar script fornecido (recomendado)
chmod +x deploy-aks.sh
./deploy-aks.sh

# Ou fazer manualmente em ordem:
kubectl apply -f 01-namespace-rbac.yaml
kubectl apply -f 02-secrets.yaml
kubectl apply -f 03-configmaps.yaml
kubectl apply -f 10-databases-postgres.yaml
kubectl apply -f 11-redis.yaml
kubectl apply -f 04-auth-service.yaml
kubectl apply -f 05-flag-service.yaml
kubectl apply -f 06-targeting-service.yaml
kubectl apply -f 07-evaluation-service.yaml
kubectl apply -f 08-analytics-service-keda.yaml
kubectl apply -f 09-ingress.yaml

# Aguardar que tudo fique pronto
kubectl rollout status deployment/auth-service -n togglemaster --timeout=5m
# (repetir para cada serviço)
```

### Passo 10: Verificar Status do Deployment

```bash
# Ver status dos pods
kubectl get pods -n togglemaster -o wide

# Ver services
kubectl get svc -n togglemaster

# Ver Ingress
kubectl get ingress -n togglemaster

# Ver HPA
kubectl get hpa -n togglemaster

# Ver KEDA ScaledObjects
kubectl get scaledobjects -n togglemaster
```

### Passo 11: Testar Acesso aos Serviços

```bash
# Port-forward para testar localmente
kubectl port-forward -n togglemaster svc/auth-service 8001:8001 &
kubectl port-forward -n togglemaster svc/evaluation-service 8004:8004 &

# Testar
curl http://localhost:8001/health
curl http://localhost:8004/health

# Ou acessar via IP externo do LoadBalancer
curl http://<EXTERNAL_IP>/auth/health
```

---

## ✅ Testes e Validação

### Script de Testes Automatizado

```bash
# Executar testes completos (local)
chmod +x run-tests.sh
./run-tests.sh

# Este script:
# 1. Testa Health Checks
# 2. Cria API Key
# 3. Testa validação de Key
# 4. Cria Feature Flags
# 5. Cria Targeting Rules
# 6. Testa Avaliação (hot path)
```

### Testes Manuais

#### 1. Criar API Key (Master)
```bash
curl -X POST http://localhost:8001/admin/keys \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer admin-secreto-123" \
  -d '{"name": "demo-key"}'

# Copiar a chave retornada
```

#### 2. Criar Feature Flag
```bash
API_KEY="tm_key_xxx"  # Cole a chave acima

curl -X POST http://localhost:8002/flags \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $API_KEY" \
  -d '{
    "name": "enable-new-feature",
    "description": "Nova funcionalidade",
    "is_enabled": true
  }'
```

#### 3. Criar Targeting Rule
```bash
curl -X POST http://localhost:8003/rules \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $API_KEY" \
  -d '{
    "flag_name": "enable-new-feature",
    "is_enabled": true,
    "rules": {
      "type": "PERCENTAGE",
      "value": 75
    }
  }'
```

#### 4. Avaliar Flag (Hot Path)
```bash
# Teste múltiplas vezes para ver cache hit
curl "http://localhost:8004/evaluate?user_id=alice&flag_name=enable-new-feature"
curl "http://localhost:8004/evaluate?user_id=bob&flag_name=enable-new-feature"
curl "http://localhost:8004/evaluate?user_id=charlie&flag_name=enable-new-feature"

# Verificar logs para "Cache HIT"
docker-compose logs evaluation-service | grep -i cache
```

---

## 📊 Monitoramento e Escalabilidade

### Teste de Carga (HPA)

```bash
# Executar teste de carga
chmod +x load-test.sh
./load-test.sh local 120

# Ou para AKS:
./load-test.sh aks 120

# Este script:
# 1. Envia milhares de requisições ao evaluation-service
# 2. Monitora o HPA aumentando as réplicas
# 3. Mostra métricas de throughput
```

### Monitorar HPA em Tempo Real

```bash
# Local (Docker)
docker stats

# AKS
kubectl get hpa -n togglemaster -w
kubectl get pods -n togglemaster -l app=evaluation-service -w
kubectl top pods -n togglemaster
```

### KEDA - Escalar baseado em SQS

```bash
# Ver KEDA ScaledObject
kubectl get scaledobjects -n togglemaster

# Ver eventos de scaling
kubectl describe scaledobject analytics-service-sqs-scaler -n togglemaster

# Ver logs do KEDA
kubectl logs -n keda -l app=keda-operator -f
```

### Logs e Debugging

```bash
# Local - Ver logs de um serviço
docker-compose logs -f evaluation-service
docker-compose logs -f auth-service

# AKS - Ver logs de um pod
kubectl logs -n togglemaster -l app=evaluation-service -f
kubectl logs -n togglemaster -f $(kubectl get pod -n togglemaster -l app=evaluation-service -o name | head -1)

# Entrar em um container (debug)
docker-compose exec evaluation-service sh

# Ou em um pod Kubernetes
kubectl exec -it -n togglemaster <pod-name> -- /bin/sh
```

---

## 📁 Estrutura dos Artefatos

```
togglemaster/
├── README.md                          # Este documento
├── docker-compose.yml                 # Configuração Docker Compose (local)
├── local-dev.sh                       # Script para rodar localmente
├── run-tests.sh                       # Script de testes
├── load-test.sh                       # Script de teste de carga
├── deploy-aks.sh                      # Script para deploy no AKS
├── install-keda.sh                    # Script para instalar KEDA
│
├── Dockerfiles:
├── auth-service.Dockerfile
├── flag-service.Dockerfile
├── targeting-service.Dockerfile
├── evaluation-service.Dockerfile
├── analytics-service.Dockerfile
│
├── Manifestos Kubernetes:
├── 01-namespace-rbac.yaml             # Namespace e RBAC
├── 02-secrets.yaml                    # Secrets (credenciais)
├── 03-configmaps.yaml                 # ConfigMaps (configurações)
├── 04-auth-service.yaml               # Deployment + Service
├── 05-flag-service.yaml               # Deployment + Service
├── 06-targeting-service.yaml          # Deployment + Service
├── 07-evaluation-service.yaml         # Deployment + Service + HPA
├── 08-analytics-service-keda.yaml     # Deployment + Service + ScaledObject (KEDA)
├── 09-ingress.yaml                    # Ingress + ClusterIssuer
├── 10-databases-postgres.yaml         # PostgreSQL StatefulSets
├── 11-redis.yaml                      # Redis Deployment
│
└── auth-service/, flag-service/, ... # Repositórios dos microsserviços
```

---

## 🎬 Checklist de Demonstração (VÍDEO)

### Duração Recomendada: 10-20 minutos

#### Segmento 1: Execução Local (3-5 min)
- [ ] Mostrar comando: `docker-compose up -d`
- [ ] Aguardar serviços iniciarem
- [ ] Executar: `docker-compose ps` (mostrar os 9 containers)
- [ ] Testar health checks: `curl http://localhost:8001/health`
- [ ] Testar Docker Compose com `docker-compose logs -f`

#### Segmento 2: Criar e Testar Data (4-6 min)
- [ ] Criar API Key via curl
- [ ] Criar Feature Flag (flag-service)
- [ ] Criar Targeting Rule (targeting-service)
- [ ] Testar avaliação com múltiplos usuários
- [ ] Mostrar que o cache funciona (evaluation-service)

#### Segmento 3: Deployment no AKS (3-5 min)
- [ ] Mostrar portal Azure com cluster provisionado
- [ ] `kubectl get nodes` (mostrar nós)
- [ ] `kubectl get pods -n togglemaster` (mostrar todos os pods)
- [ ] `kubectl get svc -n togglemaster` (mostrar services)
- [ ] `kubectl get ingress -n togglemaster` (mostrar ingress)

#### Segmento 4: Escalabilidade (4-6 min)
- [ ] Executar teste de carga: `./load-test.sh local 60`
- [ ] Abrir outro terminal: `kubectl get hpa -n togglemaster -w`
- [ ] Mostrar HPA aumentando réplicas
- [ ] Mostrar pods sendo criados: `kubectl get pods -n togglemaster -w`
- [ ] Mostrar métricas: `kubectl top pods -n togglemaster`

#### Segmento 5: KEDA e Analytics (2-3 min)
- [ ] Mostrar KEDA ScaledObject: `kubectl get scaledobjects -n togglemaster`
- [ ] Enviar mensagens para SQS (manualmente ou via script)
- [ ] Mostrar analytics-service escalando
- [ ] Verificar dados em DynamoDB (via console AWS)

#### Segmento 6: Explicação Final (1-2 min)
- [ ] Resumo da arquitetura
- [ ] Explicar diferenças entre RDS, Redis e DynamoDB
- [ ] Justificar uso de KEDA vs HPA simples
- [ ] Perguntas?

---

## 📝 Notas Importantes

### Segurança
- [ ] Nunca commit secrets em repositórios
- [ ] Use Azure Key Vault para armazenar credenciais em produção
- [ ] Configure Network Policies para isolamento de pods
- [ ] Use Pod Security Policies ou Pod Security Standards

### Performance
- [ ] Evaluation Service é otimizado para alta velocidade (cache Redis)
- [ ] Analytics Service processa eventos de forma assíncrona
- [ ] Configure resource limits e requests corretamente
- [ ] Monitore latência com o Prometheus

### Custo (Azure)
- [ ] Use Dev/Test subscription para economizar
- [ ] Configure auto-scaling apenas quando necessário
- [ ] Use spot instances para workloads não-críticas
- [ ] Revise os custos regularmente no Azure Cost Management

---

## 🆘 Troubleshooting

### Docker Compose não inicia
```bash
# Verificar portas em uso
lsof -i :8001  # ou a porta específica

# Remover containers antigos
docker-compose down -v
docker system prune -a
```

### AKS - Pods não ficam Ready
```bash
# Ver eventos do cluster
kubectl describe node

# Ver logs do pod específico
kubectl logs -n togglemaster <pod-name>

# Ver detalhes do pod
kubectl describe pod -n togglemaster <pod-name>
```

### Problemas de Conectividade entre Serviços
```bash
# Testar DNS interno
kubectl exec -it -n togglemaster <pod-name> -- nslookup flag-service

# Testar conectividade de porta
kubectl exec -it -n togglemaster <pod-name> -- wget -O- http://flag-service:8002/health
```

### HPA/KEDA não escalando
```bash
# Verificar métricas do servidor
kubectl get deployment metrics-server -n kube-system

# Ver eventos de HPA
kubectl describe hpa evaluation-service-hpa -n togglemaster

# Aumentar limite de requisições para testar
./load-test.sh local 300
```

---

## 📚 Referências

- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [KEDA Documentation](https://keda.sh/)
- [Azure Kubernetes Service](https://docs.microsoft.com/en-us/azure/aks/)
- [Docker Compose Reference](https://docs.docker.com/compose/compose-file/)

---

## 👥 Autores e Contribuições

- **Desenvolvido para**: POSTECH - Tech Challenge Fase 2
- **Data**: Janeiro 2026
- **Microsserviços**:
  - auth-service (Go) - FIAP-TCs
  - flag-service (Python) - FIAP-TCs
  - targeting-service (Python) - FIAP-TCs
  - evaluation-service (Go) - FIAP-TCs
  - analytics-service (Python) - FIAP-TCs

---

**Última atualização**: 14 de Janeiro de 2026
