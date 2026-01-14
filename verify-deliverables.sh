#!/bin/bash

# CHECKLIST DE VERIFICAÇÃO - Tech Challenge Fase 2
# Execute este script para validar que tudo está pronto

set -e

# Cores
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

PASS=0
FAIL=0

# Funções
check_pass() {
    echo -e "${GREEN}✓${NC} $1"
    ((PASS++))
}

check_fail() {
    echo -e "${RED}✗${NC} $1"
    ((FAIL++))
}

check_warn() {
    echo -e "${YELLOW}⚠${NC} $1"
}

section() {
    echo ""
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

# ============ VERIFICAÇÕES ============

section "VERIFICAÇÃO DE ARQUIVOS"

# Dockerfiles
if [ -f "auth-service.Dockerfile" ]; then
    check_pass "auth-service.Dockerfile existe"
else
    check_fail "auth-service.Dockerfile não encontrado"
fi

if [ -f "flag-service.Dockerfile" ]; then
    check_pass "flag-service.Dockerfile existe"
else
    check_fail "flag-service.Dockerfile não encontrado"
fi

if [ -f "targeting-service.Dockerfile" ]; then
    check_pass "targeting-service.Dockerfile existe"
else
    check_fail "targeting-service.Dockerfile não encontrado"
fi

if [ -f "evaluation-service.Dockerfile" ]; then
    check_pass "evaluation-service.Dockerfile existe"
else
    check_fail "evaluation-service.Dockerfile não encontrado"
fi

if [ -f "analytics-service.Dockerfile" ]; then
    check_pass "analytics-service.Dockerfile existe"
else
    check_fail "analytics-service.Dockerfile não encontrado"
fi

# Docker Compose
if [ -f "docker-compose.yml" ]; then
    check_pass "docker-compose.yml existe"
else
    check_fail "docker-compose.yml não encontrado"
fi

section "MANIFESTOS KUBERNETES"

MANIFESTS=(
    "01-namespace-rbac.yaml"
    "02-secrets.yaml"
    "03-configmaps.yaml"
    "04-auth-service.yaml"
    "05-flag-service.yaml"
    "06-targeting-service.yaml"
    "07-evaluation-service.yaml"
    "08-analytics-service-keda.yaml"
    "09-ingress.yaml"
    "10-databases-postgres.yaml"
    "11-redis.yaml"
)

for manifest in "${MANIFESTS[@]}"; do
    if [ -f "$manifest" ]; then
        check_pass "$manifest existe"
    else
        check_fail "$manifest não encontrado"
    fi
done

section "SCRIPTS"

SCRIPTS=(
    "local-dev.sh"
    "deploy-aks.sh"
    "install-keda.sh"
    "run-tests.sh"
    "load-test.sh"
)

for script in "${SCRIPTS[@]}"; do
    if [ -f "$script" ]; then
        if [ -x "$script" ]; then
            check_pass "$script existe e é executável"
        else
            check_warn "$script existe mas não é executável (chmod +x)"
        fi
    else
        check_fail "$script não encontrado"
    fi
done

section "DOCUMENTAÇÃO"

if [ -f "README.md" ]; then
    check_pass "README.md existe"
else
    check_fail "README.md não encontrado"
fi

if [ -f "DEPLOYMENT_GUIDE.md" ]; then
    check_pass "DEPLOYMENT_GUIDE.md existe"
else
    check_fail "DEPLOYMENT_GUIDE.md não encontrado"
fi

section "VERIFICAÇÃO DE REPOSITÓRIOS"

REPOS=(
    "auth-service"
    "flag-service"
    "targeting-service"
    "evaluation-service"
    "analytics-service"
)

for repo in "${REPOS[@]}"; do
    if [ -d "$repo" ]; then
        if [ -f "$repo/README.md" ]; then
            check_pass "$repo clonado e contém README"
        else
            check_warn "$repo existe mas não contém README"
        fi
    else
        check_fail "$repo não encontrado"
    fi
done

section "VERIFICAÇÃO DE DOCKER"

if command -v docker &> /dev/null; then
    check_pass "Docker está instalado"
    DOCKER_VERSION=$(docker --version)
    echo "  → $DOCKER_VERSION"
else
    check_fail "Docker não está instalado"
fi

if command -v docker-compose &> /dev/null; then
    check_pass "Docker Compose está instalado"
else
    check_fail "Docker Compose não está instalado"
fi

section "VERIFICAÇÃO DE KUBERNETES (OPCIONAL)"

if command -v kubectl &> /dev/null; then
    check_pass "kubectl está instalado"
else
    check_warn "kubectl não está instalado (opcional para AKS)"
fi

if command -v helm &> /dev/null; then
    check_pass "Helm está instalado"
else
    check_warn "Helm não está instalado (opcional para AKS)"
fi

if command -v az &> /dev/null; then
    check_pass "Azure CLI está instalado"
else
    check_warn "Azure CLI não está instalado (necessário para AKS)"
fi

section "VERIFICAÇÃO DE FERRAMENTAS DE TESTE"

if command -v curl &> /dev/null; then
    check_pass "curl está instalado"
else
    check_fail "curl não está instalado"
fi

if command -v hey &> /dev/null; then
    check_pass "hey está instalado (teste de carga)"
else
    check_warn "hey não está instalado (instale: go install github.com/rakyll/hey@latest)"
fi

if command -v ab &> /dev/null; then
    check_pass "Apache Bench está instalado"
else
    check_warn "Apache Bench não está instalado (apt-get install apache2-utils)"
fi

section "VERIFICAÇÃO DE ENVS"

# Verificar se arquivos .env existem nos repositórios
ENV_CHECKS=(
    "auth-service/.env"
    "flag-service/.env"
    "targeting-service/.env"
    "evaluation-service/.env"
    "analytics-service/.env"
)

for env_file in "${ENV_CHECKS[@]}"; do
    if [ -f "$env_file" ]; then
        check_pass "$env_file existe"
    else
        check_warn "$env_file não encontrado (será necessário para local development)"
    fi
done

section "VERIFICAÇÃO DE PORTAS"

# Verificar se portas estão livres
PORTS=(8001 8002 8003 8004 8005 5432 5433 5434 6379 8000)

echo "Verificando portas disponíveis..."
for port in "${PORTS[@]}"; do
    if ! lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1; then
        check_pass "Porta $port disponível"
    else
        check_fail "Porta $port em uso"
    fi
done 2>/dev/null || check_warn "Não foi possível verificar portas (lsof não disponível)"

section "RESUMO"

TOTAL=$((PASS + FAIL))

echo ""
echo -e "${GREEN}✓ Passou: $PASS${NC}"
echo -e "${RED}✗ Falhou: $FAIL${NC}"
echo -e "Total de verificações: $TOTAL"
echo ""

if [ $FAIL -eq 0 ]; then
    echo -e "${GREEN}✅ TUDO PRONTO PARA ENTREGA!${NC}"
    exit 0
else
    echo -e "${YELLOW}⚠️  Existem problemas a resolver${NC}"
    exit 1
fi
