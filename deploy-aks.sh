#!/bin/bash

# Script para fazer deploy completo do ToggleMaster no AKS
# Este script aplica todos os manifestos Kubernetes em ordem

set -e

echo "=========================================="
echo "Deploy do ToggleMaster no AKS"
echo "=========================================="

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Função para imprimir mensagens
log_info() {
    echo -e "${GREEN}ℹ️  $1${NC}"
}

log_warn() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Verificar se kubectl está configurado
if ! kubectl cluster-info &> /dev/null; then
    log_error "Kubectl não está configurado."
    exit 1
fi

# Obter nome do cluster
CLUSTER_NAME=$(kubectl config current-context 2>/dev/null | cut -d'/' -f2 || echo "unknown")
log_info "Cluster: $CLUSTER_NAME"

# Perguntar se deseja continuar
read -p "Deseja continuar com o deploy? (s/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Ss]$ ]]; then
    log_warn "Deploy cancelado."
    exit 0
fi

# Arrays de manifestos em ordem de aplicação
MANIFESTS=(
    "01-namespace-rbac.yaml"
    "02-secrets.yaml"
    "03-configmaps.yaml"
    "10-databases-postgres.yaml"
    "11-redis.yaml"
    "04-auth-service.yaml"
    "05-flag-service.yaml"
    "06-targeting-service.yaml"
    "07-evaluation-service.yaml"
    "08-analytics-service-keda.yaml"
    "09-ingress.yaml"
)

# Aplicar cada manifesto
for manifest in "${MANIFESTS[@]}"; do
    if [ -f "$manifest" ]; then
        log_info "Aplicando: $manifest"
        kubectl apply -f "$manifest"
        sleep 2
    else
        log_error "Arquivo não encontrado: $manifest"
    fi
done

echo ""
log_info "=========================================="
log_info "Aguardando status dos deployments..."
log_info "=========================================="
echo ""

# Aguardar rollout dos deployments
DEPLOYMENTS=(
    "auth-service"
    "flag-service"
    "targeting-service"
    "evaluation-service"
    "analytics-service"
    "postgres-auth"
    "postgres-flag"
    "postgres-targeting"
    "redis"
)

for deployment in "${DEPLOYMENTS[@]}"; do
    log_info "Aguardando $deployment..."
    kubectl rollout status deployment/$deployment -n togglemaster --timeout=5m || {
        log_warn "$deployment não ficou pronto em 5 minutos. Continuando..."
    }
done

echo ""
log_info "=========================================="
log_info "Status dos Pods"
log_info "=========================================="
echo ""

kubectl get pods -n togglemaster -o wide

echo ""
log_info "=========================================="
log_info "Status dos Services"
log_info "=========================================="
echo ""

kubectl get svc -n togglemaster

echo ""
log_info "=========================================="
log_info "Ingress"
log_info "=========================================="
echo ""

kubectl get ingress -n togglemaster

echo ""
log_info "=========================================="
log_info "HPA Status"
log_info "=========================================="
echo ""

kubectl get hpa -n togglemaster

echo ""
log_info "=========================================="
log_info "KEDA ScaledObjects"
log_info "=========================================="
echo ""

kubectl get scaledobjects -n togglemaster || log_warn "KEDA não está instalado. Execute install-keda.sh"

echo ""
echo "=========================================="
echo "✅ Deploy concluído!"
echo "=========================================="
echo ""
echo "Próximos passos:"
echo "1. Configure as credenciais AWS/Azure nos Secrets"
echo "2. Atualize o ACR_NAME nos Deployments com seu registro de container"
echo "3. Configure o DNS/Ingress para acessar os serviços"
echo "4. Teste os endpoints"
echo ""
echo "Para ver logs de um serviço:"
echo "  kubectl logs -n togglemaster -l app=auth-service -f"
echo ""
echo "Para acessar um pod:"
echo "  kubectl exec -it -n togglemaster <pod-name> -- /bin/sh"
echo ""
