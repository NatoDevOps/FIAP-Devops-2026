#!/bin/bash

# Script para rodar o ToggleMaster localmente com Docker Compose
# Sobe todos os 5 microsserviços e suas dependências (4 bancos de dados)

set -e

# Cores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}✓${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}⚠${NC} $1"
}

log_error() {
    echo -e "${RED}✗${NC} $1"
}

log_section() {
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

# Verificar se Docker está instalado
if ! command -v docker &> /dev/null; then
    log_error "Docker não está instalado."
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    log_error "Docker Compose não está instalado."
    exit 1
fi

log_section "ToggleMaster - Local Development"

# Menu
PS3='Escolha uma ação: '
options=(
    "Iniciar todos os serviços"
    "Parar todos os serviços"
    "Reiniciar todos os serviços"
    "Ver logs"
    "Ver status"
    "Limpar tudo (remover volumes)"
    "Sair"
)

select opt in "${options[@]}"
do
    case $opt in
        "Iniciar todos os serviços")
            log_section "Iniciando ToggleMaster"
            
            # Verificar estrutura de pastas
            if [ ! -f docker-compose.yml ]; then
                log_error "docker-compose.yml não encontrado no diretório atual"
                exit 1
            fi
            
            log_info "Iniciando Docker Compose..."
            docker-compose up -d
            
            log_info "Aguardando serviços ficarem prontos..."
            sleep 10
            
            # Testar conectividade
            log_section "Testando Serviços"
            
            services=(
                "auth-service:8001:/health"
                "flag-service:8002:/health"
                "targeting-service:8003:/health"
                "evaluation-service:8004:/health"
                "analytics-service:8005:/health"
            )
            
            for service in "${services[@]}"; do
                IFS=':' read -r name port endpoint <<< "$service"
                if curl -s http://localhost:$port$endpoint > /dev/null; then
                    log_info "$name está saudável"
                else
                    log_warn "$name ainda iniciando..."
                fi
            done
            
            log_section "Status dos Serviços"
            docker-compose ps
            
            echo ""
            echo "📍 Endpoints disponíveis:"
            echo "   Auth Service:       http://localhost:8001"
            echo "   Flag Service:       http://localhost:8002"
            echo "   Targeting Service:  http://localhost:8003"
            echo "   Evaluation Service: http://localhost:8004"
            echo "   Analytics Service:  http://localhost:8005"
            echo ""
            echo "💾 Bancos de Dados:"
            echo "   PostgreSQL Auth:       localhost:5432 (user: postgres, pass: postgres123)"
            echo "   PostgreSQL Flags:      localhost:5433 (user: postgres, pass: postgres123)"
            echo "   PostgreSQL Targeting:  localhost:5434 (user: postgres, pass: postgres123)"
            echo "   Redis:                 localhost:6379"
            echo "   DynamoDB Local:        http://localhost:8000"
            echo ""
            
            break
            ;;
        "Parar todos os serviços")
            log_section "Parando ToggleMaster"
            docker-compose down
            log_info "Todos os serviços foram parados"
            break
            ;;
        "Reiniciar todos os serviços")
            log_section "Reiniciando ToggleMaster"
            docker-compose down
            sleep 2
            docker-compose up -d
            log_info "Serviços reiniciados"
            sleep 5
            docker-compose ps
            break
            ;;
        "Ver logs")
            echo "Qual serviço deseja ver os logs?"
            echo "1) Todos"
            echo "2) Auth Service"
            echo "3) Flag Service"
            echo "4) Targeting Service"
            echo "5) Evaluation Service"
            echo "6) Analytics Service"
            read -p "Escolha (1-6): " log_choice
            
            case $log_choice in
                1) docker-compose logs -f ;;
                2) docker-compose logs -f auth-service ;;
                3) docker-compose logs -f flag-service ;;
                4) docker-compose logs -f targeting-service ;;
                5) docker-compose logs -f evaluation-service ;;
                6) docker-compose logs -f analytics-service ;;
                *) log_error "Opção inválida" ;;
            esac
            break
            ;;
        "Ver status")
            log_section "Status dos Serviços"
            docker-compose ps
            echo ""
            docker-compose stats --no-stream || true
            break
            ;;
        "Limpar tudo (remover volumes)")
            log_warn "Isto irá remover todos os volumes e dados. Tem certeza?"
            read -p "Digite 'sim' para confirmar: " confirm
            if [ "$confirm" = "sim" ]; then
                docker-compose down -v
                log_info "Tudo foi limpo"
            else
                log_warn "Limpeza cancelada"
            fi
            break
            ;;
        "Sair")
            break
            ;;
        *) log_error "Opção inválida";;
    esac
done
