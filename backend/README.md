# Snapspend API

Go backend for Snapspend. Plain `net/http` (Go 1.22+ routing), PostgreSQL via `pgx`, JWT auth, and Gemini over its REST API for the AI parts.

## Run locally

```bash
cp .env.example .env      # set JWT_SECRET, and GEMINI_API_KEY if you want AI
make db                   # Postgres in Docker on :5432
make run                  # API on :8080, migrations run on start
make test                 # unit tests (no database or API key needed)
```

Or everything in Docker: `make up`.

## Layout

```
cmd/api/            entry point: config, DB, HTTP server, graceful shutdown
internal/config/    env variables
internal/db/        connection pool + embedded SQL migrations
internal/httpx/     JSON helpers, error format, logging / recover / CORS middleware
internal/auth/      register, login, JWT, auth middleware
internal/category/  default + custom categories
internal/expense/   expenses CRUD and monthly stats
internal/gemini/    small Gemini REST client: JSON output, SSE streaming, function calling
internal/ai/        receipt scan, text → expense, spending chat, monthly insights, rate limit
internal/server/    routes
```

## Conventions

- **Money** is an integer in minor units: `amount_minor: 4500000` + `currency: "UZS"` = 45 000 so'm. No floats.
- **Errors** always look like `{"error": {"code": "validation", "message": "..."}}`.
- **Offline sync**: the app sends its own `client_id` (UUID). Posting the same expense twice returns the existing one with `200` instead of creating a duplicate.
- **Months** are counted in the user's timezone: `?month=2026-11&tz=Asia/Tashkent`.
- Every query is scoped by `user_id`, so one user can never read or change another's data.

## How the AI parts work

- **The API key stays on the server.** The app never talks to Gemini directly.
- **Structured output.** Receipt and text parsing ask Gemini for JSON that matches a schema. The schema guarantees valid JSON, not correct values, so the answer is still checked: a date in the future or a negative total gets flagged or rejected.
- **Drafts, not saves.** `/receipts/scan` and `/expenses/parse` return a draft. The user checks it in the app and saves it through the normal `POST /expenses`.
- **Chat uses function calling.** The model gets two tools, `get_spending_summary` and `list_expenses`, and answers from real numbers instead of guessing. The answer streams back over SSE. Gemini 3 thought signatures are passed back with each tool call, as the API requires.
- **Insights are cached** per user, month and language. Gemini is only called again when that month's expenses change.
- **Cost and abuse limits**: per-user token bucket (bursts of 8, then one call every 4 s), 6 MB image cap, image type checked from the bytes, request timeouts.

## Endpoints

All `/api/v1` routes except register/login need `Authorization: Bearer <token>`.

| Method | Path | Notes |
|---|---|---|
| GET | `/healthz` | DB ping |
| POST | `/api/v1/auth/register` | `{email, password, name}` → `{token, expires_at, user}` |
| POST | `/api/v1/auth/login` | `{email, password}` → same as register |
| GET | `/api/v1/me` | current user |
| GET | `/api/v1/categories` | 8 defaults are created on sign-up |
| POST | `/api/v1/categories` | `{name, color, icon}` |
| PATCH | `/api/v1/categories/{id}` | any of `name`, `color`, `icon` |
| DELETE | `/api/v1/categories/{id}` | its expenses become uncategorized |
| GET | `/api/v1/expenses` | `?month=&tz=` or `?from=&to=`, `?category_id=`, `?limit=`, `?offset=` |
| POST | `/api/v1/expenses` | `201` created, `200` if `client_id` already exists |
| GET | `/api/v1/expenses/{id}` | |
| PUT | `/api/v1/expenses/{id}` | full replace |
| DELETE | `/api/v1/expenses/{id}` | |
| GET | `/api/v1/stats` | `?month=2026-11&tz=Asia/Tashkent` → totals per currency and category |
| POST | `/api/v1/receipts/scan` | multipart `image` (+ `tz`) → draft expense with items |
| POST | `/api/v1/expenses/parse` | `{text: "lunch 45k yesterday", tz}` → draft expense |
| POST | `/api/v1/chat` | `{messages: [{role, text}], tz, lang}` → SSE: `tool`, `delta`, `done`, `error` |
| GET | `/api/v1/insights` | `?month=&tz=&lang=en\|uz\|ru[&refresh=1]` → summary + highlights |

### Example

```bash
curl -X POST localhost:8080/api/v1/expenses/parse \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"text": "tushlik 45 ming kecha naqd", "tz": "Asia/Tashkent"}'
```

```json
{
  "merchant": "",
  "note": "tushlik",
  "amount_minor": 4500000,
  "currency": "UZS",
  "category_id": "80d876da-bacf-4a91-9022-6e16f1194707",
  "payment_method": "cash",
  "spent_at": "2026-11-28T12:00:00+05:00",
  "source": "ai_text",
  "items": [],
  "uncertain": []
}
```

## Environment

| Variable | Required | |
|---|---|---|
| `DATABASE_URL` | yes | Postgres connection string |
| `JWT_SECRET` | yes | 32+ random characters |
| `PORT` | no | default 8080 |
| `GEMINI_API_KEY` | no | without it, AI routes return 503 `ai_disabled` |
| `GEMINI_MODEL` | no | default `gemini-3.8-flash` |
| `CORS_ORIGINS` | no | comma-separated origins for the web build |
