package server

import (
	"net/http"

	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/oxunov713/snapspend/backend/internal/ai"
	"github.com/oxunov713/snapspend/backend/internal/auth"
	"github.com/oxunov713/snapspend/backend/internal/category"
	"github.com/oxunov713/snapspend/backend/internal/config"
	"github.com/oxunov713/snapspend/backend/internal/expense"
	"github.com/oxunov713/snapspend/backend/internal/gemini"
	"github.com/oxunov713/snapspend/backend/internal/httpx"
)

// New wires stores and handlers together and returns the full router.
// Go 1.22+ ServeMux understands "METHOD /path/{id}", so no router library is needed.
func New(cfg config.Config, db *pgxpool.Pool) http.Handler {
	tokens := auth.NewTokens(cfg.JWTSecret, cfg.TokenTTL)
	categories := category.NewStore(db)

	authH := auth.NewHandler(auth.NewStore(db), tokens)
	categoryH := category.NewHandler(categories)
	expenseH := expense.NewHandler(expense.NewStore(db), categories)

	// without a key the AI handler answers 503, everything else works as usual
	var aiSvc *ai.Service
	if cfg.GeminiAPIKey != "" {
		model := gemini.New(cfg.GeminiAPIKey, cfg.GeminiModel)
		if cfg.GeminiBaseURL != "" {
			model.WithBaseURL(cfg.GeminiBaseURL)
		}
		aiSvc = ai.NewService(model, db, categories)
	}
	aiH := ai.NewHandler(aiSvc)

	mux := http.NewServeMux()

	// public
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, r *http.Request) {
		if err := db.Ping(r.Context()); err != nil {
			httpx.Error(w, http.StatusServiceUnavailable, "db_down", "database is not reachable")
			return
		}
		httpx.JSON(w, http.StatusOK, map[string]string{"status": "ok"})
	})
	mux.HandleFunc("POST /api/v1/auth/register", authH.Register)
	mux.HandleFunc("POST /api/v1/auth/login", authH.Login)

	// everything below needs a token
	private := func(pattern string, h http.HandlerFunc) {
		mux.Handle(pattern, tokens.Middleware(h))
	}

	private("GET /api/v1/me", authH.Me)

	private("GET /api/v1/categories", categoryH.List)
	private("POST /api/v1/categories", categoryH.Create)
	private("PATCH /api/v1/categories/{id}", categoryH.Update)
	private("DELETE /api/v1/categories/{id}", categoryH.Delete)

	private("GET /api/v1/expenses", expenseH.List)
	private("POST /api/v1/expenses", expenseH.Create)
	private("GET /api/v1/expenses/{id}", expenseH.Get)
	private("PUT /api/v1/expenses/{id}", expenseH.Update)
	private("DELETE /api/v1/expenses/{id}", expenseH.Delete)

	private("GET /api/v1/stats", expenseH.Stats)

	private("POST /api/v1/receipts/scan", aiH.Guard(aiH.ScanReceipt))
	private("POST /api/v1/expenses/parse", aiH.Guard(aiH.ParseText))
	private("POST /api/v1/chat", aiH.Guard(aiH.Chat))
	private("GET /api/v1/insights", aiH.Guard(aiH.Insights))

	// Recover sits inside LogRequests, so a request that panicked still gets logged with its 500
	return httpx.LogRequests(httpx.CORS(cfg.CORSOrigins, httpx.Recover(mux)))
}
