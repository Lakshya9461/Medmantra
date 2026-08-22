# MedMantra 💊

> **Pharmacy Management System** — monorepo scaffold  
> Backend: FastAPI + PostgreSQL | Mobile: Flutter (Android + iOS)

---

## Repository Layout

```
medmantra/
├── backend/          # FastAPI + SQLAlchemy 2.0 + Alembic
│   ├── app/
│   │   ├── api/        # Route handlers
│   │   ├── core/       # Config & JWT security
│   │   ├── db/         # Engine, session, declarative base
│   │   ├── models/     # SQLAlchemy ORM models
│   │   ├── schemas/    # Pydantic v2 schemas
│   │   ├── services/   # Business logic
│   │   └── tests/      # Pytest async tests
│   ├── alembic/        # DB migrations
│   ├── Dockerfile
│   ├── docker-compose.yml
│   └── requirements.txt
│
└── mobile/           # Flutter 3.x — Android + iOS
    └── lib/
        ├── core/       # Theme, network (Dio), constants
        ├── data/       # Drift local DB + remote API client
        ├── features/   # Feature-first modules (home, billing, inventory…)
        └── widgets/    # Shared reusable widgets
```

---

## Prerequisites

| Tool | Minimum version |
|------|----------------|
| Docker + Docker Compose | 24.x / 2.x |
| Python | 3.12 (only needed outside Docker) |
| Flutter SDK | 3.19+ |
| Android Studio / Xcode | Latest stable |

---

## 🚀 Running the Backend

```bash
# 1. Copy the environment template
cp backend/.env.example backend/.env

# 2. Build and start API + Postgres
cd backend
docker-compose up --build

# API is available at http://localhost:8000
# OpenAPI docs:   http://localhost:8000/docs
# ReDoc:          http://localhost:8000/redoc
```

### Verify the health endpoint

```bash
curl http://localhost:8000/health
# → {"status":"ok","service":"MedMantra","version":"0.1.0"}
```

### Run backend tests (without Docker)

```bash
cd backend
python -m venv .venv && source .venv/bin/activate   # Windows: .venv\Scripts\activate
pip install -r requirements.txt
pytest -v
```

### Run Alembic migrations

```bash
# Inside the backend container:
docker-compose exec api alembic upgrade head

# Or locally (with .env loaded):
cd backend
alembic upgrade head
```

---

## 📱 Running the Mobile App

```bash
cd mobile

# Install dependencies
flutter pub get

# Run code generation (Drift + Riverpod)
dart run build_runner build --delete-conflicting-outputs

# Launch on a connected device / emulator
flutter run
```

> **Android emulator** — the app targets `http://10.0.2.2:8000` by default,
> which maps to `localhost` on your host machine.
>
> **iOS simulator** — override the URL at build time:
> ```bash
> flutter run --dart-define=API_BASE_URL=http://localhost:8000
> ```

### Placeholder home screen

The app opens a screen that shows the **MedMantra** logo and a **Ping Backend** button.  
Tapping it calls `GET /health` and displays the live response.

---

## 🌗 Dark mode

The app respects the system theme preference out of the box.  
Toggle it in your device/emulator Settings → Display to see both themes.

---

## Environment Variables (Backend)

| Variable | Description | Default |
|----------|-------------|---------|
| `DATABASE_URL` | Async Postgres DSN | `postgresql+asyncpg://...` |
| `JWT_SECRET` | HS256 signing secret | *(must be set in prod)* |
| `JWT_ALGORITHM` | JWT algorithm | `HS256` |
| `JWT_ACCESS_TOKEN_EXPIRE_MINUTES` | Token TTL | `60` |
| `S3_BUCKET` | Object storage bucket | *(placeholder)* |
| `S3_ACCESS_KEY` | S3/R2 access key | *(placeholder)* |
| `S3_SECRET_KEY` | S3/R2 secret key | *(placeholder)* |
| `S3_ENDPOINT_URL` | S3/R2 endpoint | *(placeholder)* |
| `FCM_SERVER_KEY` | Firebase Cloud Messaging key | *(placeholder)* |
| `CORS_ORIGINS` | JSON list of allowed origins | `["http://localhost:3000"]` |

---

## Development Workflow

### Backend hot-reload

The `docker-compose.yml` mounts `./app` as a read-only volume into the container.  
Uvicorn runs with `--reload` awareness — restart the container after changing `main.py` or `api.py`:

```bash
docker-compose restart api
```

### Mobile hot-reload

`flutter run` already provides hot-reload (`r`) and hot-restart (`R`) in the terminal.

### Adding a new feature (mobile)

1. Create `lib/features/<feature_name>/`
2. Add a `<feature_name>_page.dart` and `<feature_name>_provider.dart`
3. Register the route in `lib/app.dart`

### Adding a new API endpoint (backend)

1. Create `backend/app/api/<feature>.py` with an `APIRouter`
2. Register it in `backend/app/api.py`
3. Add a Pydantic schema in `backend/app/schemas/`
4. Add an ORM model in `backend/app/models/`
5. Generate a migration: `alembic revision --autogenerate -m "add_<feature>"`

---

## License

Proprietary — © MedMantra. All rights reserved.
