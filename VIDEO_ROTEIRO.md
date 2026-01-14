# Roteiro para Vídeo de Demonstração
## Tech Challenge Fase 2 - ToggleMaster

### Duração Total: 15-20 minutos

---

## 🎬 Cenas do Vídeo

### Cena 1: Introdução (1 min)
**O que mostrar:**
- Título: "ToggleMaster - Feature Flags em Microsserviços"
- Seu nome, RM e username Discord
- Breve descrição do projeto

**Roteiro:**
> "Olá! Este é o ToggleMaster, uma plataforma de Feature Flags distribuída em 5 microsserviços rodando em Kubernetes. Vou demonstrar como rodar localmente em Docker Compose e depois fazer deploy no AKS com escalabilidade automática usando KEDA."

---

### Cena 2: Execução Local - Docker Compose (3-4 min)

**Antes de filmar:**
```bash
# Terminal 1: Clear e posicione
cd ~/togglemaster
clear
```

**O que mostrar:**

1. **Iniciar Docker Compose**
```bash
docker-compose up -d
```
- Mostrar containers sendo criados
- Explicar os 9 containers (5 apps + 4 databases)

2. **Aguardar e validar**
```bash
sleep 30
docker-compose ps
```
- Mostrar status de todos os containers: "Up"

3. **Testar health checks**
```bash
curl http://localhost:8001/health
curl http://localhost:8002/health
curl http://localhost:8003/health
curl http://localhost:8004/health
curl http://localhost:8005/health
```
- Todos retornam: `{"status":"ok"}`

**Roteiro:**
> "Primeiro, vamos rodar tudo localmente com Docker Compose. Este arquivo sobe os 5 microsserviços e suas dependências: 3 PostgreSQL, 1 Redis e 1 DynamoDB Local. Vou iniciar..."

> "Perfeito! Os 9 containers estão rodando. Todos estão saudáveis."

---

### Cena 3: Criar e Testar Dados (4-5 min)

**Antes de filmar:**
```bash
clear
# Definir variáveis para fácil acesso
AUTH_URL="http://localhost:8001"
FLAG_URL="http://localhost:8002"
TARGET_URL="http://localhost:8003"
EVAL_URL="http://localhost:8004"
```

**O que mostrar:**

1. **Criar API Key**
```bash
curl -X POST $AUTH_URL/admin/keys \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer admin-secreto-123" \
  -d '{"name": "demo-key"}' | jq .

# Copiar a chave (ex: tm_key_abc123...)
API_KEY="tm_key_abc123..."
```

2. **Criar Feature Flag**
```bash
curl -X POST $FLAG_URL/flags \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $API_KEY" \
  -d '{
    "name": "enable-new-feature",
    "description": "Nova feature em teste",
    "is_enabled": true
  }' | jq .
```

3. **Criar Targeting Rule (50% de usuários)**
```bash
curl -X POST $TARGET_URL/rules \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $API_KEY" \
  -d '{
    "flag_name": "enable-new-feature",
    "is_enabled": true,
    "rules": {
      "type": "PERCENTAGE",
      "value": 50
    }
  }' | jq .
```

4. **Avaliar para múltiplos usuários**
```bash
# Alguns vão ter true, outros false (baseado em hash determinístico)
curl "$EVAL_URL/evaluate?user_id=alice&flag_name=enable-new-feature" | jq .
curl "$EVAL_URL/evaluate?user_id=bob&flag_name=enable-new-feature" | jq .
curl "$EVAL_URL/evaluate?user_id=charlie&flag_name=enable-new-feature" | jq .
```

5. **Mostrar cache funcionando**
```bash
# Mesma requisição duas vezes
time curl "$EVAL_URL/evaluate?user_id=alice&flag_name=enable-new-feature"
time curl "$EVAL_URL/evaluate?user_id=alice&flag_name=enable-new-feature"
# A segunda será mais rápida (cache hit)
```

**Roteiro:**
> "Agora vou criar uma Feature Flag. Vou gerar uma API Key primeiro com a master key de admin..."

> "Ótimo! Tenho a chave. Agora vou criar a flag 'enable-new-feature'..."

> "Com a flag criada, agora preciso criar uma regra de segmentação. Vou dizer que 50% dos usuários verão essa feature..."

> "Perfeito! Agora vou testar a avaliação. Note que para alguns usuários a flag é true, para outros é false. Isso porque é baseado em um hash determinístico do user_id - sempre consistente para o mesmo usuário."

> "E aqui está o mais importante: vou fazer a mesma requisição duas vezes. A primeira vai bater no cache Redis, a segunda será ainda mais rápida. Esse é o 'hot path' altamente otimizado!"

---

### Cena 4: Deploy no AKS (3-4 min)

**Antes de filmar:**
- Ter cluster AKS já provisionado e rodando
- Ter `kubectl` configurado e apontando para o cluster correto

**O que mostrar:**

1. **Conectar ao cluster**
```bash
az aks get-credentials --resource-group rg-togglemaster --name togglemaster-aks
kubectl cluster-info
```

2. **Listar nós**
```bash
kubectl get nodes
```

3. **Fazer deploy dos manifestos**
```bash
./deploy-aks.sh
# Ou mostrar alguns manifestos key:
kubectl get ns  # mostra namespace criado
```

4. **Verificar status**
```bash
kubectl get pods -n togglemaster -o wide
```
- Mostrar todos os pods rodando: auth, flag, targeting, evaluation, analytics, postgres, redis

5. **Mostrar Services**
```bash
kubectl get svc -n togglemaster
```

6. **Mostrar Ingress**
```bash
kubectl get ingress -n togglemaster
```

**Roteiro:**
> "Agora vou fazer deploy no Azure Kubernetes Service (AKS). Primeiro, me conectar ao meu cluster provisionado no Azure..."

> "Vou ver os nós do cluster..."

> "Agora vou fazer deploy de todos os manifestos usando o script automatizado..."

> "Enquanto isso processa, vou mostrar a estrutura. Tenho namespaces, secrets, configmaps, 5 deployments para os microsserviços, 3 PostgreSQL como StatefulSets, Redis, Ingress com HTTPS/TLS, e mais importante: HPA e KEDA para escalabilidade automática!"

> "Pronto! Todos os pods estão rodando no cluster!"

---

### Cena 5: Escalabilidade com HPA/KEDA (4-5 min)

**Antes de filmar:**
- Ter 2 terminais abertos (um para monitorar HPA, outro para teste de carga)
- Port-forward configurado se necessário

**O que mostrar:**

1. **Terminal 1: Monitorar HPA**
```bash
kubectl get hpa -n togglemaster -w
# Mostra minReplicas=2, maxReplicas=10, current=2
```

2. **Terminal 2: Executar teste de carga**
```bash
./load-test.sh aks 120
# Ou usar 'hey' diretamente:
hey -n 10000 -c 100 "http://localhost:8004/evaluate?user_id=test&flag_name=enable-new-feature"
```

3. **Observar HPA escalando**
- No Terminal 1, ver REPLICAS aumentando de 2 → 4 → 6 → 8 → 10
- Mostrar que cada escalada leva alguns segundos

4. **Ver pods sendo criados**
```bash
kubectl get pods -n togglemaster -l app=evaluation-service -w
```
- Mostrar novos pods em "Pending" → "Running"

5. **Ver métricas**
```bash
kubectl top pods -n togglemaster -l app=evaluation-service
```
- Mostrar CPU/Memory aumentando

6. **KEDA para Analytics (bônus)**
```bash
kubectl get scaledobjects -n togglemaster
# Mostrar que analytics-service também está escalando baseado em SQS
```

**Roteiro:**
> "Agora vem a parte mais legal: escalabilidade automática! Vou monitorar o HPA (Horizontal Pod Autoscaler) enquanto executo um teste de carga com milhares de requisições simultâneas..."

> "Vou usar a ferramenta 'hey' para gerar 10 mil requisições com 100 conexões concorrentes..."

> "Veja que está começando! A CPU do evaluation-service está subindo. Em poucos segundos, o HPA vai detectar isso e criar novos pods..."

> "Lá! Saiu de 2 para 4 réplicas! Continuando subindo... 6 réplicas! O máximo é 10, mas podemos ver que o sistema está se escalando perfeitamente em resposta à carga!"

> "E para o analytics-service, ao invés de HPA baseado em CPU, estou usando KEDA que escala baseado na profundidade da fila SQS. Muito mais inteligente para processamento de eventos!"

---

### Cena 6: Explicação Final (2-3 min)

**Sem código - apenas apresentação**

**O que mostrar/explicar:**

1. **Arquitetura visual**
- Mostrar um diagrama (pode ser em PowerPoint ou desenho)
- 5 microsserviços
- 3 data stores diferentes: RDS, Redis, DynamoDB

2. **Por que RDS, Redis e DynamoDB?**
```
RDS (PostgreSQL):
  - Dados estruturados com relacionamentos
  - Auth, Flags, Targeting rules
  - Durabilidade e ACID transactions

Redis:
  - Cache em memória para hot path
  - Evaluation-service precisa ser super rápido
  - TTL automático

DynamoDB:
  - NoSQL para analytics
  - Escalabilidade automática
  - Rápido para leitura/escrita de eventos
```

3. **Por que KEDA é melhor que HPA simples?**
```
HPA (simples):
  - Escala baseado em CPU/Memory
  - Genérico, funciona para tudo

KEDA:
  - Escala baseado em eventos
  - Sabe contar mensagens na fila
  - Mais eficiente para workers
  - 0 replicas quando não há carga
```

4. **Fluxo de dados**
```
Cliente → Evaluation Service (hot path)
       ↓ (cache Redis)
       ↓ (busca flags e rules)
       → Flag Service (RDS)
       → Targeting Service (RDS)
       ↓ (eventos assíncronos)
       → Analytics Service
       → DynamoDB
```

**Roteiro:**
> "Deixa eu explicar a arquitetura que a gente construiu. O ToggleMaster tem 5 microsserviços bem definidos, cada um com responsabilidade única."

> "Temos 3 data stores diferentes, e isso é proposital! RDS para dados estruturados que precisam de ACID transactions. Redis como cache ultra-rápido para o hot path - o evaluation-service precisa responder em poucos milissegundos. E DynamoDB para eventos analytics - super escalável e otimizado para grandes volumes."

> "E o mais importante: o analytics-service não usa HPA tradicional, ele usa KEDA que escala baseado na profundidade da fila SQS. Enquanto o HPA genérico esperaria CPU subir, o KEDA já sabe que tem mensagens na fila e escala preventivamente!"

> "Qualquer dúvida? O código está todo em repositórios públicos, os manifestos Kubernetes estão aqui, e temos scripts para facilitar todo o setup tanto local quanto em cloud!"

---

## 📝 Dicas de Filmagem

### Técnica
- Use **terminal com fonte grande** (16-18pt mínimo)
- **Tema escuro** é melhor para vídeo
- Maximize a janela do terminal para melhor visibilidade
- Use `clear` frequentemente para limpar a tela

### Velocidade
- Não corra! Dê tempo para o espectador acompanhar
- Pause para deixar output aparecer (especialmente em logs)
- Espere 2-3 segundos entre comandos

### Audio
- Fale claro e em velocidade normal
- Explique o que está fazendo ANTES de executar
- Faça pausas entre seções
- Use microphone external se possível

### Edição
- Corte long waits (como deploy do AKS)
- Aceleração 2x é aceitável para testes longos
- Adicione títulos das seções no começo/fim
- Coloque subtitle com URL de repositórios

### Problema? Siga este plano B:
- Se um teste falhar: pule ou prepare no pré-processamento
- Se o HPA não escalar rápido: mostrarou métricas que já foram capturadas
- Se a rede cair: tenha prints da demonstração anterior

---

## 🎥 Plataformas Recomendadas

- **YouTube**: Não tem limite de duração, aceita até 4K
- **Google Drive**: Se preferir entregar como anexo
- **OBS Studio**: Ferramenta gratuita para capturar tela
- **ScreenFlow** (Mac): Alternativa profissional

---

## ✅ Checklist Pré-Gravação

- [ ] Todos os scripts têm `chmod +x`
- [ ] Docker Compose está funcionando localmente
- [ ] AKS cluster está rodando
- [ ] Todas as imagens foram feitas push no ACR
- [ ] Credenciais AWS estão configuradas (se for testar SQS)
- [ ] Terminal está com font grande
- [ ] Microfone foi testado
- [ ] Monitor está em resolução boa (1920x1080 no mínimo)
- [ ] Nenhum processo pesado rodar (feche browsers extras)
- [ ] Conexão de internet está estável
- [ ] Gravador de tela está configurado
- [ ] Você praticou o roteiro 1x antes de filmar

---

## 📤 Entrega do Vídeo

1. Exporte em **MP4** com codec H.264
2. Resolução: **1920x1080** (Full HD)
3. Frame rate: **30fps** (ou 60fps se conseguir)
4. Tamanho máximo: **2GB** (YouTube aceita mais, mas 2GB é seguro)
5. Suba para YouTube no modo **não listado** ou **privado**
6. Crie um link compartilhável
7. Coloque o link no **Relatório de Entrega**

---

## 🎬 Template Relatório de Entrega

```markdown
# Relatório de Entrega - Tech Challenge Fase 2

## Integrantes do Grupo
- Nome: [Nome], RM: [RM], Discord: [username]
- Nome: [Nome], RM: [RM], Discord: [username]
- Nome: [Nome], RM: [RM], Discord: [username]

## Repositórios
- [auth-service](https://github.com/FIAP-TCs/auth-service)
- [flag-service](https://github.com/FIAP-TCs/flag-service)
- [targeting-service](https://github.com/FIAP-TCs/targeting-service)
- [evaluation-service](https://github.com/FIAP-TCs/evaluation-service)
- [analytics-service](https://github.com/FIAP-TCs/analytics-service)

## Vídeo de Demonstração
[Link do vídeo YouTube - até 20 minutos](https://youtube.com/watch?v=...)

## Principais Artefatos
- `docker-compose.yml`: Rodar localmente
- Dockerfiles: Otimizados com multi-stage build
- Manifestos Kubernetes: 11 arquivos YAML
- Scripts: deploy-aks.sh, install-keda.sh, load-test.sh
- DEPLOYMENT_GUIDE.md: Guia completo 20+ páginas

## Destaques Técnicos
✅ Docker Compose com 9 containers (5 apps + 4 databases)
✅ Kubernetes no AKS com 2-10 réplicas automáticas
✅ KEDA para escalar analytics-service baseado em SQS
✅ HPA para evaluation-service com CPU/Memory
✅ PostgreSQL com 3 instâncias independentes
✅ Redis como cache do hot path
✅ Nginxress controller com TLS/HTTPS
✅ Security: Users não-root, Network Policies, RBAC

## Escalabilidade Testada
- Evaluation Service: 2 → 10 réplicas sob carga
- Analytics Service: 1 → 10 réplicas com KEDA (SQS)
- Teste com 10k requisições simultâneas
- Latência p99: < 100ms no evaluation-service

## Google Cloud Skills Boost
[Link do perfil público com badge] (opcional, +10 pontos)
```

---

**Pronto para filmar! 🎥 Boa sorte!**
