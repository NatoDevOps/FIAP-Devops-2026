#!/bin/bash

# Script de teste de carga usando Apache Bench ou hey
# Simula muitas requisições para testar o HPA/KEDA

# Cores
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}ℹ${NC} $1"; }
log_success() { echo -e "${GREEN}✓${NC} $1"; }
log_warn() { echo -e "${YELLOW}⚠${NC} $1"; }

ENVIRONMENT=${1:-local}
DURATION=${2:-60}

if [ "$ENVIRONMENT" = "local" ]; then
    EVAL_URL="http://localhost:8004/evaluate"
    KUBE_NS="default"
    log_info "Ambiente: Local (Docker Compose)"
elif [ "$ENVIRONMENT" = "aks" ]; then
    # Para AKS, você precisa ter port-forward configurado
    EVAL_URL="http://localhost:8004/evaluate"
    KUBE_NS="togglemaster"
    log_info "Ambiente: AKS"
    log_info "Certifique-se de ter port-forward configurado:"
    log_info "  kubectl port-forward -n togglemaster svc/evaluation-service 8004:8004"
else
    echo "Uso: $0 [local|aks] [duration_seconds]"
    echo "Exemplo: $0 local 120"
    exit 1
fi

echo ""
echo "=========================================="
echo "ToggleMaster - Load Test"
echo "=========================================="
echo ""

# Verificar se ferramentas de teste estão instaladas
if command -v hey &> /dev/null; then
    TEST_TOOL="hey"
    log_success "usando 'hey' para testes de carga"
elif command -v ab &> /dev/null; then
    TEST_TOOL="ab"
    log_success "usando 'ab' (Apache Bench) para testes de carga"
else
    log_warn "nenhuma ferramenta de teste encontrada"
    echo "Instale 'hey' ou 'Apache Bench':"
    echo "  - hey: go install github.com/rakyll/hey@latest"
    echo "  - ab:  apt-get install apache2-utils"
    exit 1
fi

# Parâmetros de teste
NUM_REQUESTS=10000
CONCURRENCY=100
USER_IDS=("user-1" "user-2" "user-3" "user-4" "user-5" "user-6" "user-7" "user-8" "user-9" "user-10")

echo ""
log_info "Iniciando teste de carga..."
log_info "Duração: ${DURATION}s"
log_info "URL: $EVAL_URL"
log_info "Concorrência: $CONCURRENCY"
echo ""

# Monitorar HPA em tempo real
if [ "$ENVIRONMENT" = "aks" ]; then
    log_info "Monitorando HPA em outro terminal..."
    echo "  kubectl get hpa -n $KUBE_NS -w"
    echo ""
fi

# Executar teste baseado na ferramenta disponível
if [ "$TEST_TOOL" = "hey" ]; then
    log_info "Teste de carga com HEY (10k requisições, 100 concorrentes)"
    echo ""
    
    # Criar URL com parâmetros aleatórios
    for i in {1..5}; do
        USER_ID="${USER_IDS[$((RANDOM % ${#USER_IDS[@]}))]}"
        TEST_URL="$EVAL_URL?user_id=$USER_ID&flag_name=enable-new-dashboard"
        
        echo "Round $i/5 - Testing with User: $USER_ID"
        hey -n 2000 -c 100 "$TEST_URL" 2>/dev/null | tail -20
        echo ""
        
        if [ $i -lt 5 ]; then
            log_info "Aguardando 10s antes do próximo round..."
            sleep 10
        fi
    done

elif [ "$TEST_TOOL" = "ab" ]; then
    log_info "Teste de carga com Apache Bench"
    echo ""
    
    for i in {1..5}; do
        USER_ID="${USER_IDS[$((RANDOM % ${#USER_IDS[@]}))]}"
        TEST_URL="$EVAL_URL?user_id=$USER_ID&flag_name=enable-new-dashboard"
        
        echo "Round $i/5 - Testing with User: $USER_ID"
        ab -n 2000 -c 100 "$TEST_URL" 2>&1 | grep -E "Requests/sec|Time per request|Failed requests"
        echo ""
        
        if [ $i -lt 5 ]; then
            log_info "Aguardando 10s antes do próximo round..."
            sleep 10
        fi
    done
fi

echo ""
echo "=========================================="
log_success "Teste de carga concluído!"
echo "=========================================="
echo ""
echo "Verificar resultados:"
echo ""

if [ "$ENVIRONMENT" = "local" ]; then
    echo "1. Ver status dos containers:"
    echo "   docker-compose ps"
    echo ""
    echo "2. Ver logs do evaluation-service:"
    echo "   docker-compose logs -f evaluation-service"
    echo ""
    echo "3. Ver logs do Redis:"
    echo "   docker-compose logs -f redis"
    echo ""
elif [ "$ENVIRONMENT" = "aks" ]; then
    echo "1. Ver status do HPA:"
    echo "   kubectl get hpa -n $KUBE_NS"
    echo ""
    echo "2. Ver pods:"
    echo "   kubectl get pods -n $KUBE_NS -l app=evaluation-service"
    echo ""
    echo "3. Ver logs:"
    echo "   kubectl logs -n $KUBE_NS -l app=evaluation-service -f"
    echo ""
fi

echo "Dicas:"
echo "- Observe como o HPA/KEDA aumenta as réplicas conforme a carga aumenta"
echo "- Verifique as métricas no Azure Monitor (se usar AKS)"
echo "- Teste com diferentes números de requisições"
echo ""
