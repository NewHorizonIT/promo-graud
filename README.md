# PromoGuard

**Smart Multi-Channel Voucher & Anti-Fraud Promotion Engine**

PromoGuard cho phép admin tạo chiến dịch khuyến mãi với rule engine linh hoạt, phân phối mã voucher đa kênh, và chống gian lận theo thời gian thực.

---

## Tech Stack

| Layer | Công nghệ |
|-------|-----------|
| Backend | Spring Boot 4 · Java 21 |
| Frontend | React 19 · TypeScript · TanStack Query · shadcn/ui |
| Database | PostgreSQL 16 (Flyway migration) |
| Cache / Lock | Redis — Upstash Serverless |
| Email | Resend / Gmail SMTP |
| Background Jobs | JobRunr · Spring Batch |
| Hosting | Railway (BE + DB) · Vercel (FE) |
| CI | GitHub Actions |

---

## Tính năng chính

- **Campaign & Rule Engine** — 5 loại rule: giảm trực tiếp, giảm phần trăm, mua X tặng Y, tiered, flash sale
- **Voucher Generation** — Generic (dùng chung) và Unique (riêng từng người), sinh hàng loạt qua Spring Batch
- **Multi-channel Distribution** — Email (Resend / SMTP) và Webhook, retry tối đa 3 lần
- **Redeem với Distributed Lock** — Redis SETNX chống race condition, FCFS tại 500 req/s
- **Anti-fraud** — Rate limiting (sliding window), multi-account detection, block im lặng
- **Analytics Dashboard** — ROI, redemption rate, fraud stats; cache Redis ≤ 5 phút

---

## Cấu trúc repo

```
promo-graud/
├── promo-graud-be/          # Spring Boot 3 — Java 21
│   └── src/main/java/
│       └── modules/
│           ├── auth/
│           ├── campaigns/
│           ├── voucher/
│           ├── orders/
│           ├── products/
│           ├── rules/
│           ├── user/
│           └── analytics/
├── promo-graud-fe/          # React + TypeScript + Vite
│   └── src/
│       ├── pages/
│       ├── components/
│       ├── features/
│       ├── services/
│       └── config/
├── docs/
│   ├── prd.md
│   ├── architecture.md
│   ├── database.md
│   ├── api_design.swagger.yml
│   └── adr/                 # 17 ADRs
├── docker-compose.yml       # PostgreSQL + Redis cho local dev
└── Makefile                 # Shortcut commands
```

---

## Bắt đầu nhanh (Local)

### Yêu cầu

- Java 21+
- Node.js 22+
- Docker & Docker Compose v2

### 1. Clone repo

```bash
git clone https://github.com/NewHorizonIT/promo-graud.git
cd promo-graud
```

### 2. Cấu hình env

```bash
cp .env.example .env
cp promo-graud-fe/.env.example promo-graud-fe/.env.local
```

Mở `.env` và điền các giá trị PostgreSQL/Redis cho Docker Compose. Giá trị tối thiểu để chạy local:

```env
POSTGRES_USER=root
POSTGRES_PASSWORD=123456
POSTGRES_DB=promo_graud_db
POSTGRES_PORT=5431

REDIS_HOST=localhost
REDIS_PORT=6378

SPRING_DATASOURCE_URL=jdbc:postgresql://localhost:5431/promo_graud_db
SPRING_DATASOURCE_USERNAME=root
SPRING_DATASOURCE_PASSWORD=123456

BACKEND_PORT=8080
```

> Phần còn lại (JWT, CORS, admin account...) đã có default trong `application-dev.yaml` — không cần điền để chạy local.

File `promo-graud-fe/.env.local` đã có sẵn giá trị mặc định, không cần sửa khi chạy local:

```env
VITE_API_BASE=http://localhost:8080/api/v1
VITE_WS_URL=ws://localhost:8080/ws
```

### 3. Khởi động PostgreSQL + Redis

```bash
make up
```

Kiểm tra containers đã healthy:

```bash
make logs
```

### 4. Chạy backend

```bash
make be-run
```

Flyway tự chạy migration khi khởi động. Swagger UI: `http://localhost:8080/swagger-ui.html`

Tài khoản admin mặc định: `admin` / `123456`

### 5. Chạy frontend

```bash
make fe-install   # chỉ cần chạy 1 lần hoặc khi thay đổi package.json
make fe-dev
```

Truy cập: `http://localhost:5173`

---

## Makefile commands

| Command | Mô tả |
|---------|-------|
| `make up` | Khởi động Docker (PostgreSQL + Redis) |
| `make down` | Dừng Docker |
| `make logs` | Xem log Docker containers |
| `make be-run` | Chạy backend (dev profile) |
| `make be-test` | Chạy unit tests |
| `make be-build` | Build JAR (skip tests) |
| `make be-validate` | Chạy Checkstyle |
| `make fe-install` | Cài Node dependencies |
| `make fe-dev` | Chạy frontend dev server |
| `make fe-build` | Build frontend production |
| `make fe-lint` | Chạy ESLint |
| `make fe-format` | Format code với Prettier |
| `make dev` | `make up` + `make be-run` (backend only) |

---

## Environment Variables

### Backend (`.env`)

Các biến **bắt buộc** (không có default):

| Biến | Mô tả |
|------|-------|
| `POSTGRES_USER` | PostgreSQL username (dùng bởi Docker Compose) |
| `POSTGRES_PASSWORD` | PostgreSQL password |
| `POSTGRES_DB` | Tên database |
| `POSTGRES_PORT` | Port expose ra host (ví dụ `5431`) |
| `REDIS_PORT` | Port Redis expose ra host (ví dụ `6378`) |
| `SPRING_DATASOURCE_URL` | JDBC URL, ví dụ `jdbc:postgresql://localhost:5431/promo_graud_db` |
| `SPRING_DATASOURCE_USERNAME` | Phải khớp với `POSTGRES_USER` |
| `SPRING_DATASOURCE_PASSWORD` | Phải khớp với `POSTGRES_PASSWORD` |

Các biến **tùy chọn** (đã có default trong `application-dev.yaml`):

| Biến | Default | Mô tả |
|------|---------|-------|
| `BACKEND_PORT` | `8080` | Port backend |
| `REDIS_HOST` | `localhost` | Redis host |
| `ADMIN_USERNAME` | `admin` | Tài khoản admin khởi tạo |
| `ADMIN_PASSWORD` | `123456` | Mật khẩu admin |
| `ADMIN_EMAIL` | — | Email admin |
| `CORS_ALLOWED_ORIGINS` | `http://localhost:5173` | Origins được phép |
| `EMAIL_NAME` | — | Gmail SMTP username |
| `PASSWORD` | — | Gmail SMTP app password |
| `RESEND_API_KEY` | — | Resend API key (thay thế SMTP) |
| `WEBHOOK_URL` | — | Discord webhook URL |

> Trên production (Railway), tất cả biến trên đều cần được set đầy đủ qua Railway environment.

### Frontend (`promo-graud-fe/.env.local`)

| Biến | Default (local) | Mô tả |
|------|-----------------|-------|
| `VITE_API_BASE` | `http://localhost:8080/api/v1` | URL backend REST API |
| `VITE_WS_URL` | `ws://localhost:8080/ws` | URL WebSocket (notification) |

---

## CI/CD

| Branch | Trigger | Kết quả |
|--------|---------|---------|
| `develop` (push) | GitHub Actions CI | Build + Checkstyle + Test → auto-deploy **staging** (Railway + Vercel) |
| `main` (push) | GitHub Actions CI | Build + Checkstyle + Test → auto-deploy **production** (Railway + Vercel) |

CI pipeline: `.github/workflows/ci.yml`

---

## API Documentation

Swagger UI (khi chạy local): `http://localhost:8080/swagger-ui.html`

OpenAPI spec: `docs/api_design.swagger.yml`

Base URL: `/api/v1`

---

## Git Workflow

```
main
 └── develop
      └── feature/[module]-[feature-name]
```

- Conventional Commits: `feat:`, `fix:`, `chore:`, `test:`, `docs:`
- Không push thẳng lên `develop`/`main`
- Bắt buộc PR + 1 reviewer + CI pass trước khi merge

---

## Tài liệu

| File | Nội dung |
|------|---------|
| `docs/architecture.md` | Kiến trúc, component diagram, sequence diagram |
| `docs/database.md` | Schema đầy đủ, ERD, DBML |
| `docs/api_design.swagger.yml` | API contract (OpenAPI 3.0) |
| `docs/adr/` | 17 Architecture Decision Records |
| `docs/prd.md` | Product Requirements Document |
