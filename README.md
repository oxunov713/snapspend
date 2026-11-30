# Snapspend

An expense tracker where you barely type. Snap a receipt and AI reads it, or write "lunch 45k yesterday" and the form fills itself. Then ask in plain words where your money went.

<p>
  <img src="docs/screenshots/home.png" width="200" alt="Home screen">
  <img src="docs/screenshots/quick-add.png" width="200" alt="Adding an expense with AI">
  <img src="docs/screenshots/chat.png" width="200" alt="Chat about spending">
  <img src="docs/screenshots/insights.png" width="200" alt="Monthly insights">
</p>

## Features

- **Receipt scanning.** Camera or gallery photo → Gemini reads the shop, date, total and items. Lines it couldn't read clearly are highlighted for you to check before saving.
- **Quick add from text.** Understands shorthand in Uzbek, Russian and English: "45k", "1,2 mln", "kecha", "вчера".
- **Ask AI.** A chat that answers from your real data through function calling ("Checked 37 expenses · Nov 1 – Nov 29") and streams the answer as it's written.
- **Monthly insights.** AI summary with highlights, cached on the server so it isn't regenerated on every open.
- **Offline-first.** Everything is saved on the phone first (Hive) and synced when the internet is back. Retries never create duplicates.
- **Three languages:** English, O‘zbekcha, Русский.
- **UZS and USD**, kept apart in totals.

## Stack

| | |
|---|---|
| App | Flutter, Riverpod 3 (code generation), go_router, Dio, Hive CE, fl_chart, camera |
| API | Go (`net/http`, no framework), PostgreSQL + pgx, JWT, bcrypt |
| AI | Gemini REST API: structured JSON output, vision, function calling, SSE streaming |

## How it fits together

```
Flutter app ──► Go API ──► PostgreSQL
  │  Hive (offline copy)  └──► Gemini (the API key never leaves the server)
  └─ sync queue: pending changes go out when online
```

- The app writes every change to Hive first, marked as pending, and a sync pushes it. Each expense carries a `client_id` made on the phone, so the server can tell a retry from a new expense.
- AI routes return drafts. Nothing AI-made is saved until you confirm it.
- AI calls are rate-limited per user, images are size- and type-checked, and Gemini's JSON is validated before it reaches the app.

## Run it

**API** (needs Docker for Postgres, Go 1.26+):

```bash
cd backend
cp .env.example .env    # add GEMINI_API_KEY for the AI features
make db && make run
```

**App** (Flutter 3.50+):

```bash
cd app
flutter pub get
dart run build_runner build
flutter run --dart-define=API_URL=http://10.0.2.2:8080   # Android emulator → your machine
```

On a real phone, use your computer's local IP instead of `10.0.2.2`.

## Tests

```bash
cd backend && go test ./...   # Gemini client, receipt/text parsing, chat tool loop, rate limiter
cd app && flutter test        # offline sync against a fake server, money parsing, SSE parser, stats
```

More details: [backend/README.md](backend/README.md) · [app/README.md](app/README.md)
