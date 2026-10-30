<div align="center">

# learn_go_api — API REST em Go com Clean Architecture

Estudo prático de **Go 1.25 + Gin + PostgreSQL** aplicando Clean Architecture (controller → usecase → repository) com Docker.

[🔗 Repositório](https://github.com/Guilherme-V-Rocha/learn_go_api) · `[Repo only — sem demo ao vivo]`

</div>

---

## 🎯 Sobre

Projeto de estudo para aprender **Go no backend** construindo uma API REST completa de gestão de produtos, com:

- **Clean Architecture em camadas** — controller, usecase, repository, model, db
- **Gin** como framework HTTP (leve, rápido, idiomático)
- **PostgreSQL** via `lib/pq` (driver canônico)
- **Docker + docker-compose** para subir API + banco com um comando
- **CRUD completo** de produtos (5 endpoints REST)
- **DI manual** no entrypoint — sem framework de injeção, escolha deliberada para entender as dependências

### Por que este projeto existe

Em 2026, iniciei estudo de backend com Go para complementar minha stack frontend (Next.js/React). Aprender uma linguagem nova só faz sentido construindo algo concreto — então implementei uma API REST completa, com persistência real e arquitetura em camadas, ao invés de seguir tutoriais isolados.

Este repo é o laboratório onde testei: como estruturar packages em Go, como separar responsabilidades HTTP vs. regra de negócio vs. acesso a dados, e como contêinerizar tudo para deploy simples.

---

## 🛠️ Stack

| Tecnologia        | Versão  | Uso                                          |
| ----------------- | ------- | -------------------------------------------- |
| Go                | 1.25.5  | Linguagem                                    |
| Gin               | v1.12.0 | Framework HTTP (router, middleware, binding) |
| lib/pq            | v1.12.3 | Driver PostgreSQL (database/sql)             |
| PostgreSQL        | 12      | Banco de dados (via Docker)                  |
| Docker            | —       | Contêiner da aplicação                       |
| docker-compose    | —       | Orquestração app + db                        |

> Sem ORM — acesso direto via `database/sql` + `lib/pq`. Escolha deliberada para entender SQL cru e o ciclo de vida de conexões.

---

## 📁 Estrutura

```
learn_go_api/
├── cmd/
│   └── main.go                      # Entry point: monta DI manual, sobe Gin na :8000
├── controller/
│   └── product_controller.go        # HTTP handlers (parseia request, chama usecase)
├── usecase/
│   └── product_usecase.go           # Regras de negócio (orquestra repository)
├── repository/
│   └── product_respository.go       # Acesso a dados (SQL contra Postgres) ⚠️ ver nota
├── model/
│   └── (entidades de domínio)       # Structs Product etc.
├── db/
│   └── (conexão Postgres)           # ConnectDB() — string de conexão e pool
├── Dockerfile                       # Build Go 1.25.5 → binário `main`
├── docker-compose.yml               # Serviços: go-app + go_db (Postgres 12)
├── go.mod                           # Module `go-api`, Go 1.25.5
├── go.sum                           # Checksums de dependências
└── (sem README, sem testes, sem migrations — ver ⚠️ abaixo)
```

### Fluxo de uma requisição

```
HTTP Request
    ↓
Gin Router (cmd/main.go)
    ↓
controller/product_controller.go    → parseia body/params, valida entrada
    ↓
usecase/product_usecase.go          → aplica regras de negócio
    ↓
repository/product_respository.go   → monta e roda SQL
    ↓
PostgreSQL (container go_db)
    ↓
Response JSON via Gin
```

### Por que essa separação?

- **Controller** conhece HTTP mas não SQL — fácil de trocar framework (Gin → Echo, Fiber, net/http) sem tocar regra de negócio
- **Usecase** não conhece HTTP nem banco — fácil de testar isoladamente com mock de repository
- **Repository** não conhece regra de negócio — fácil de trocar Postgres por outro storage sem tocar usecase
- **Model** é compartilhado entre as camadas — structs de domínio puro, sem tags de ORM

---

## 📡 Endpoints

| Método  | Rota                       | Handler                              | Descrição                  |
| ------- | -------------------------- | ------------------------------------ | -------------------------- |
| `GET`   | `/products`                | `ProductController.GetProducts`      | Lista todos os produtos    |
| `POST`  | `/product`                 | `ProductController.CreateProduct`    | Cria um novo produto       |
| `GET`   | `/product/:productId`      | `ProductController.GetProductById`   | Busca produto por ID       |
| `PUT`   | `/update-product`          | `ProductController.UpdateProduct`    | Atualiza produto           |
| `DELETE`| `/delete-product/:productId` | `ProductController.DeleteProduct`  | Remove produto por ID      |

> ⚠️ **Convenções REST inconsistentes** — vale padronizar numa próxima iteração:
> - `/products` (GET, plural) vs `/product` (POST, singular) — escolher um
> - `/update-product` e `/delete-product` com verbo na URL — REST canônico usa `/products/:id` com método PUT/DELETE, sem verbo explícito
> - `PUT /update-product` sem `:id` na URL — depende do body para identificar o recurso

---

## 🚀 Como rodar

### Pré-requisitos

- Docker + Docker Compose

### Subir a stack completa

```bash
git clone https://github.com/Guilherme-V-Rocha/learn_go_api
cd learn_go_api
docker-compose up --build
```

Isso sobe dois containers:

| Container   | Imagem              | Porta      | Função                |
| ----------- | ------------------- | ---------- | --------------------- |
| `go-app`    | `go-api-tutorial`   | `8000:8000`| API Gin               |
| `go_db`     | `postgres:12`       | `5432:5432`| PostgreSQL 12         |

Acesse a API em `http://localhost:8000`.

### Rodar localmente (sem Docker)

Se quiser rodar só o Go e manter o Postgres no Docker:

```bash
# 1. Subir só o banco
docker-compose up -d go_db

# 2. Rodar a API localmente
go run cmd/main.go
```

> Requer Go 1.25.5 instalado localmente.

### Build manual

```bash
go build -o main cmd/main.go
./main
```

---

## 🗄️ Banco de dados

Postgres 12, configurado via `docker-compose.yml`:

| Variável          | Valor       | Observação                                  |
| ----------------- | ----------- | ------------------------------------------- |
| `POSTGRES_USER`   | `postgres`  | Default                                     |
| `POSTGRES_PASSWORD` | `1234`    | ⚠️ **Credencial fraca — projeto de estudo** |
| `POSTGRES_DB`     | `postgres`  | Default                                     |
| Volume            | `pgdata`    | Persiste dados entre reinícios              |

> ⚠️ **Sem migrations versionadas no repo.** O schema da tabela `products` precisa ser criado manualmente após subir o banco (ou está hardcoded em algum lugar do `repository/` — vale confirmar). Recomendação futura: adicionar `golang-migrate` ou `goose` para migrations versionadas.

---

## 📦 Dependências diretas

Apenas duas dependências diretas em `go.mod` — projeto enxuto:

```go
require (
    github.com/gin-gonic/gin v1.12.0   // HTTP framework
    github.com/lib/pq v1.12.3          // Postgres driver
)
```

Tudo o mais (validator, sonic JSON, sse, etc.) é transitivo, puxado pelo Gin.

---

## ⚠️ Pontos de melhoria (estudo contínuo)

| # | Item                  | Estado atual                  | Sugestão                                    |
| - | --------------------- | ----------------------------- | ------------------------------------------- |
| 1 | Testes                | Nenhum arquivo `_test.go`     | Adicionar testes unitários por camada + testes de integração com banco em container efêmero |
| 2 | Migrations            | Não versionadas               | Adicionar `golang-migrate` ou `goose`       |
| 3 | Config externa        | Porta `:8000` e credenciais hardcoded | `.env` + `godotenv` ou `viper`        |
| 4 | Credenciais no compose| `postgres/1234` em texto puro | Mover para `.env` (já no `.gitignore`)     |
| 5 | Typo no arquivo       | `product_respository.go` (perdeu "po") | Renomear para `product_repository.go` |
| 6 | Convenção REST        | Verbo na URL (`/update-product`) | Migrar para `/products/:id` + método HTTP |
| 7 | Logging estruturado   | `gin.Default()` (stdout)      | Adicionar `slog` ou `zerolog` com níveis    |
| 8 | Graceful shutdown     | `server.Run()` bloqueante     | Usar `http.Server` + `signal.NotifyContext` |
| 9 | Health check          | Ausente                       | Adicionar `GET /health` para o Docker       |
| 10| README                | Não existia (este arquivo é novo) | Manter atualizado                       |

> Estes pontos **não são críticos para um projeto de estudo**, mas valem como roadmap para evoluir a API até um nível production-ready.

---

## 🎯 Aprendizados pretendidos

Este projeto foi construído para exercitar:

- **Estruturação de packages em Go** — convenção `cmd/` para entrypoint, packages por responsabilidade
- **Clean Architecture sem framework de DI** — composição manual de dependências no `main.go`
- **Lifecycle de conexão com banco** — `database/sql` + `lib/pq`, pool de conexões
- **Binding e validação do Gin** — parse de JSON, path params, query params
- **Dockerização de app Go** — multi-stage build (neste caso, single-stage simples)
- **docker-compose como ambiente de dev** — banco + app orquestrados

---

## 📄 Licença

Projeto open source para fins de estudo. Sinta-se livre para usar como base, mas personalize o conteúdo para refletir sua própria trajetória de aprendizado.
