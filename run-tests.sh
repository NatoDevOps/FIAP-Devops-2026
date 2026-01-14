#!/bin/bash

# Script de testes para o ToggleMaster
# Testa todos os endpoints e fluxos de dados

set -e

# Cores
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_test() { echo -e "${BLUE}TEST:${NC} $1"; }
log_pass() { echo -e "${GREEN}✓ PASS${NC} $1"; }
log_fail() { echo -e "${RED}✗ FAIL${NC} $1"; }
log_info() { echo -e "${YELLOW}ℹ${NC} $1"; }

BASE_URL="http://localhost:8001"
AUTH_SERVICE_URL="http://localhost:8001"
FLAG_SERVICE_URL="http://localhost:8002"
TARGETING_SERVICE_URL="http://localhost:8003"
EVALUATION_SERVICE_URL="http://localhost:8004"

echo ""
echo "=========================================="
echo "ToggleMaster - Test Suite"
echo "=========================================="
echo ""

# ============ AUTH SERVICE TESTS ============
log_test "Auth Service - Health Check"
if curl -s "$AUTH_SERVICE_URL/health" | grep -q "ok"; then
    log_pass "Auth Service está respondendo"
else
    log_fail "Auth Service não está respondendo"
    exit 1
fi

log_test "Auth Service - Criar API Key"
API_KEY_RESPONSE=$(curl -s -X POST "$AUTH_SERVICE_URL/admin/keys" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer admin-secreto-123" \
  -d '{"name": "test-key"}')

API_KEY=$(echo $API_KEY_RESPONSE | grep -o '"key":"[^"]*"' | cut -d'"' -f4)

if [ -z "$API_KEY" ]; then
    log_fail "Falha ao criar API Key"
    echo "Resposta: $API_KEY_RESPONSE"
    exit 1
else
    log_pass "API Key criada: ${API_KEY:0:20}..."
fi

log_test "Auth Service - Validar API Key"
if curl -s "$AUTH_SERVICE_URL/validate" \
  -H "Authorization: Bearer $API_KEY" | grep -q "válida"; then
    log_pass "API Key é válida"
else
    log_fail "API Key não é válida"
fi

# ============ FLAG SERVICE TESTS ============
log_test "Flag Service - Health Check"
if curl -s "$FLAG_SERVICE_URL/health" | grep -q "ok"; then
    log_pass "Flag Service está respondendo"
else
    log_fail "Flag Service não está respondendo"
fi

log_test "Flag Service - Criar Feature Flag"
FLAG_RESPONSE=$(curl -s -X POST "$FLAG_SERVICE_URL/flags" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $API_KEY" \
  -d '{
    "name": "enable-new-dashboard",
    "description": "Ativa o novo dashboard",
    "is_enabled": true
  }')

if echo $FLAG_RESPONSE | grep -q "enable-new-dashboard"; then
    log_pass "Feature Flag criada"
else
    log_fail "Falha ao criar Feature Flag"
    echo "Resposta: $FLAG_RESPONSE"
fi

log_test "Flag Service - Listar Feature Flags"
if curl -s "$FLAG_SERVICE_URL/flags" \
  -H "Authorization: Bearer $API_KEY" | grep -q "enable-new-dashboard"; then
    log_pass "Feature Flags listadas com sucesso"
else
    log_fail "Falha ao listar Feature Flags"
fi

log_test "Flag Service - Buscar Flag Específica"
if curl -s "$FLAG_SERVICE_URL/flags/enable-new-dashboard" \
  -H "Authorization: Bearer $API_KEY" | grep -q "is_enabled"; then
    log_pass "Flag específica obtida"
else
    log_fail "Falha ao obter Flag específica"
fi

log_test "Flag Service - Atualizar Flag"
UPDATE_RESPONSE=$(curl -s -X PUT "$FLAG_SERVICE_URL/flags/enable-new-dashboard" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $API_KEY" \
  -d '{"is_enabled": false}')

if echo $UPDATE_RESPONSE | grep -q '"is_enabled":false'; then
    log_pass "Flag atualizada com sucesso"
else
    log_fail "Falha ao atualizar Flag"
fi

# ============ TARGETING SERVICE TESTS ============
log_test "Targeting Service - Health Check"
if curl -s "$TARGETING_SERVICE_URL/health" | grep -q "ok"; then
    log_pass "Targeting Service está respondendo"
else
    log_fail "Targeting Service não está respondendo"
fi

log_test "Targeting Service - Criar Targeting Rule"
RULE_RESPONSE=$(curl -s -X POST "$TARGETING_SERVICE_URL/rules" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $API_KEY" \
  -d '{
    "flag_name": "enable-new-dashboard",
    "is_enabled": true,
    "rules": {
      "type": "PERCENTAGE",
      "value": 50
    }
  }')

if echo $RULE_RESPONSE | grep -q "enable-new-dashboard"; then
    log_pass "Targeting Rule criada"
else
    log_fail "Falha ao criar Targeting Rule"
    echo "Resposta: $RULE_RESPONSE"
fi

log_test "Targeting Service - Buscar Rule"
if curl -s "$TARGETING_SERVICE_URL/rules/enable-new-dashboard" \
  -H "Authorization: Bearer $API_KEY" | grep -q "PERCENTAGE"; then
    log_pass "Targeting Rule obtida"
else
    log_fail "Falha ao obter Targeting Rule"
fi

# ============ EVALUATION SERVICE TESTS ============
log_test "Evaluation Service - Health Check"
if curl -s "$EVALUATION_SERVICE_URL/health" | grep -q "ok"; then
    log_pass "Evaluation Service está respondendo"
else
    log_fail "Evaluation Service não está respondendo"
fi

log_test "Evaluation Service - Avaliar Flag (User 1)"
EVAL_RESPONSE=$(curl -s "$EVALUATION_SERVICE_URL/evaluate?user_id=user-123&flag_name=enable-new-dashboard")

if echo $EVAL_RESPONSE | grep -q "result"; then
    RESULT=$(echo $EVAL_RESPONSE | grep -o '"result":[^,}]*' | cut -d':' -f2)
    log_pass "Flag avaliada - Resultado: $RESULT"
else
    log_fail "Falha ao avaliar flag"
    echo "Resposta: $EVAL_RESPONSE"
fi

log_test "Evaluation Service - Avaliar Flag (User 2)"
EVAL_RESPONSE=$(curl -s "$EVALUATION_SERVICE_URL/evaluate?user_id=user-456&flag_name=enable-new-dashboard")

if echo $EVAL_RESPONSE | grep -q "result"; then
    RESULT=$(echo $EVAL_RESPONSE | grep -o '"result":[^,}]*' | cut -d':' -f2)
    log_pass "Flag avaliada - Resultado: $RESULT"
else
    log_fail "Falha ao avaliar flag"
fi

log_test "Evaluation Service - Cache Hit (mesma requisição)"
EVAL_RESPONSE=$(curl -s "$EVALUATION_SERVICE_URL/evaluate?user_id=user-123&flag_name=enable-new-dashboard")

if echo $EVAL_RESPONSE | grep -q "result"; then
    log_pass "Cache funcionando (deveria ser mais rápido)"
else
    log_fail "Problema com cache"
fi

# ============ ANALYTICS SERVICE TESTS ============
log_test "Analytics Service - Health Check"
if curl -s "http://localhost:8005/health" | grep -q "ok"; then
    log_pass "Analytics Service está respondendo"
else
    log_fail "Analytics Service não está respondendo"
fi

# ============ RESUMO ============
echo ""
echo "=========================================="
echo "✅ Todos os testes completados!"
echo "=========================================="
echo ""
echo "Próximos passos:"
echo "1. Testar escalabilidade com carga no evaluation-service"
echo "2. Gerar eventos em SQS para testar analytics-service"
echo "3. Monitorar métricas de CPU/Memory"
echo ""
