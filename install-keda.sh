#!/bin/bash

# Script para instalar KEDA no cluster AKS
# KEDA: Kubernetes Event-driven Autoscaling
# Necessário para escalar pods baseado em eventos de fila (SQS, Azure Service Bus, etc)

set -e

echo "=========================================="
echo "Instalando KEDA no cluster Kubernetes"
echo "=========================================="

# Verificar se helm está instalado
if ! command -v helm &> /dev/null; then
    echo "❌ Helm não encontrado. Instale o Helm primeiro:"
    echo "   https://helm.sh/docs/intro/install/"
    exit 1
fi

# Verificar se kubectl está configurado
if ! kubectl cluster-info &> /dev/null; then
    echo "❌ Kubectl não está configurado. Configure o acesso ao cluster primeiro."
    exit 1
fi

# Adicionar repositório KEDA Helm
echo "📦 Adicionando repositório Helm KEDA..."
helm repo add kedacore https://kedacore.github.io/charts
helm repo update

# Criar namespace para KEDA
echo "📂 Criando namespace 'keda'..."
kubectl create namespace keda --dry-run=client -o yaml | kubectl apply -f -

# Instalar KEDA
echo "⚙️  Instalando KEDA..."
helm install keda kedacore/keda \
  --namespace keda \
  --set serviceAccount.annotations."azure\.workload\.identity/client-id"="YOUR_CLIENT_ID" \
  --wait \
  --timeout 5m

echo ""
echo "✅ KEDA instalado com sucesso!"
echo ""
echo "Verificando a instalação:"
kubectl get pods -n keda

echo ""
echo "KEDA está pronto para ser usado."
echo "Você pode agora criar ScaledObjects para escalar seus workloads."
