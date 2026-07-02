# Prática DevOps — Kubernetes (Minikube + Helm + Ingress)

Implantação no **Kubernetes (Minikube)** da mesma aplicação 3-tier da prática
anterior ([devops-containerized-3-tier-web](https://github.com/guiathayde/devops-containerized-3-tier-web)) — lista de tarefas com **frontend** (React + Nginx),
**backend** (Node.js + Express) e **PostgreSQL** — empacotada em um **Helm
Chart** e publicada via **Ingress** em `http://k8s.local`.

> Documentação completa (aplicação, roteiro de testes e artefatos Kubernetes):
> [`relatorio.pdf`](relatorio.pdf) (fonte em [`docs/relatorio.tex`](docs/relatorio.tex)).

## Imagens no Docker Hub

| Componente | Imagem | Tags |
|------------|--------|------|
| frontend   | [`guiathayde/tasks-frontend`](https://hub.docker.com/r/guiathayde/tasks-frontend) | `1.0.0`, `latest` |
| backend    | [`guiathayde/tasks-backend`](https://hub.docker.com/r/guiathayde/tasks-backend)   | `1.0.0`, `latest` |
| db         | `postgres:16-alpine` (imagem oficial) | — |

## Arquitetura no Kubernetes

```
                              Cluster Kubernetes (Minikube)
 ┌──────────────────────────────────────────────────────────────────────┐
 │  Ingress (host: k8s.local)                                             │
 │      │                                                                 │
 │      ▼                                                                 │
 │  Service tasks-app-frontend (ClusterIP :80)                            │
 │      │                                                                 │
 │      ▼                                                                 │
 │  Deployment frontend  (2 réplicas)  ── Nginx + SPA React               │
 │      │  proxy /api/ ─►                              ▲ ConfigMap (nginx) │
 │      ▼                                                                 │
 │  Service tasks-app-backend (ClusterIP :3000)                           │
 │      │                                                                 │
 │      ▼                                                                 │
 │  Deployment backend   (2 réplicas)  ── Node.js + Express               │
 │      │  DB_* ◄─ Secret                              ▲ Secret (db creds) │
 │      ▼                                                                 │
 │  Service tasks-app-db (headless :5432)                                 │
 │      │                                                                 │
 │      ▼                                                                 │
 │  StatefulSet db (1 réplica) ── PostgreSQL 16  ──►  PVC 1Gi (RWO)        │
 └──────────────────────────────────────────────────────────────────────┘
```

## Objetos Kubernetes criados pelo chart

| Objeto | Nome | Função |
|--------|------|--------|
| Deployment | `tasks-app-frontend` | 2 réplicas Nginx + SPA |
| Deployment | `tasks-app-backend` | 2 réplicas da API Express |
| StatefulSet | `tasks-app-db` | PostgreSQL com volume estável |
| Service (ClusterIP) | `tasks-app-frontend` | Porta 80 no cluster |
| Service (ClusterIP) | `tasks-app-backend` | Porta 3000 no cluster |
| Service (headless) | `tasks-app-db` | DNS estável do banco (5432) |
| Ingress | `tasks-app-ingress` | Publica o frontend em `k8s.local` |
| Secret | `tasks-app-db-credentials` | Credenciais do banco |
| ConfigMap | `tasks-app-frontend-nginx` | Config do Nginx (reverse-proxy) |
| PVC | `data-tasks-app-db-0` | Volume persistente (1Gi) |

## Estrutura do projeto

```
pratica-2/
├── backend/                 # código + Dockerfile do backend (Node/Express)
├── frontend/                # código + Dockerfile do frontend (React/Nginx)
├── tasks-app/               # Helm Chart
│   ├── Chart.yaml
│   ├── values.yaml
│   └── templates/           # Deployment, Service, Secret, ConfigMap,
│                            # StatefulSet, Ingress, NOTES.txt, _helpers.tpl
├── docs/relatorio.tex       # fonte da documentação
└── relatorio.pdf            # documentação (PDF)
```

## Como implantar

Pré-requisitos: **Docker**, **minikube**, **kubectl** e **helm** instalados.

```bash
# 1. Cluster + Ingress
minikube start
minikube addons enable ingress

# 2. (opcional) reconstruir/publicar as imagens no Docker Hub
docker build -t guiathayde/tasks-backend:1.0.0  ./backend  && docker push guiathayde/tasks-backend:1.0.0
docker build -t guiathayde/tasks-frontend:1.0.0 ./frontend && docker push guiathayde/tasks-frontend:1.0.0

# 3. Instalar o chart
helm install tasks-app ./tasks-app
kubectl rollout status deploy/tasks-app-backend
kubectl rollout status deploy/tasks-app-frontend
kubectl rollout status statefulset/tasks-app-db

# 4. Mapear k8s.local para o IP do Minikube
echo "$(minikube ip)  k8s.local" | sudo tee -a /etc/hosts
```

Acesse **http://k8s.local**.

> **macOS/Windows (driver Docker):** o IP do Minikube não é roteável
> diretamente. Mapeie `k8s.local` para `127.0.0.1` no `/etc/hosts` e mantenha
> `minikube tunnel` rodando em outro terminal.

Comandos úteis:

```bash
helm lint ./tasks-app                     # validação do chart
helm template tasks-app ./tasks-app       # renderiza os manifestos
kubectl get all,ingress,secret,configmap,pvc -l app.kubernetes.io/part-of=tasks-app
helm upgrade tasks-app ./tasks-app        # aplicar alterações
helm uninstall tasks-app                  # remover a aplicação
```

## Roteiro de testes (resumo)

Todas as chamadas passam pelo Ingress (`Host: k8s.local`):

```bash
curl -H 'Host: k8s.local' http://k8s.local/api/health          # {"status":"ok"}
curl -H 'Host: k8s.local' -X POST -H 'Content-Type: application/json' \
     -d '{"title":"Estudar Kubernetes"}' http://k8s.local/api/tasks
curl -H 'Host: k8s.local' http://k8s.local/api/tasks           # lista
curl -H 'Host: k8s.local' -X PATCH  http://k8s.local/api/tasks/1   # alterna "done"
curl -H 'Host: k8s.local' -X DELETE http://k8s.local/api/tasks/1   # remove (204)
```

Teste de persistência (PVC): `kubectl delete pod tasks-app-db-0` e verifique
que as tarefas continuam existindo após o pod ser recriado.

O roteiro completo, com resultados, está no [`relatorio.pdf`](relatorio.pdf).
