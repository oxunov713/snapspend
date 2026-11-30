package ai

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net/http"
	"strconv"
	"strings"
	"sync"
	"time"
	"unicode/utf8"

	"golang.org/x/time/rate"

	"github.com/oxunov713/snapspend/backend/internal/gemini"
	"github.com/oxunov713/snapspend/backend/internal/httpx"
)

const maxImageBytes = 6 << 20 // 6 MB; the app compresses photos to well under that

type Handler struct {
	svc     *Service // nil when GEMINI_API_KEY isn't set
	limiter *userLimiter
}

func NewHandler(svc *Service) *Handler {
	// each user: bursts of up to 8 AI calls, then one every 4 seconds
	return &Handler{svc: svc, limiter: newUserLimiter(rate.Every(4*time.Second), 8)}
}

// Guard wraps every AI route: AI switched off → 503, too many calls → 429.
// It also gives the request more time: AI answers can take longer than
// the server's default 30-second write timeout.
func (h *Handler) Guard(next http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if h.svc == nil {
			httpx.Error(w, http.StatusServiceUnavailable, "ai_disabled", "AI features are not configured on this server")
			return
		}
		if !h.limiter.allow(httpx.UserID(r.Context())) {
			w.Header().Set("Retry-After", "5")
			httpx.Error(w, http.StatusTooManyRequests, "rate_limited", "too many AI requests, try again in a few seconds")
			return
		}
		_ = http.NewResponseController(w).SetWriteDeadline(time.Now().Add(3 * time.Minute))
		next(w, r)
	}
}

// ScanReceipt: POST /receipts/scan, multipart form with "image" and optional "tz".
func (h *Handler) ScanReceipt(w http.ResponseWriter, r *http.Request) {
	r.Body = http.MaxBytesReader(w, r.Body, maxImageBytes+1<<20)
	file, _, err := r.FormFile("image")
	if err != nil {
		httpx.Error(w, http.StatusBadRequest, "bad_image", "send the photo as multipart field \"image\" (max 6 MB)")
		return
	}
	defer file.Close()

	img, err := io.ReadAll(io.LimitReader(file, maxImageBytes+1))
	if err != nil || len(img) > maxImageBytes {
		httpx.Error(w, http.StatusRequestEntityTooLarge, "bad_image", "image must be under 6 MB")
		return
	}
	// trust the bytes, not the file name or the client's Content-Type
	mime := http.DetectContentType(img)
	if mime != "image/jpeg" && mime != "image/png" && mime != "image/webp" {
		httpx.Error(w, http.StatusUnsupportedMediaType, "bad_image", "image must be JPEG, PNG or WebP")
		return
	}

	loc, ok := location(w, r.FormValue("tz"))
	if !ok {
		return
	}

	ctx, cancel := context.WithTimeout(r.Context(), 90*time.Second)
	defer cancel()
	draft, err := h.svc.ScanReceipt(ctx, httpx.UserID(r.Context()), img, mime, loc)
	if err != nil {
		aiError(w, r, err)
		return
	}
	httpx.JSON(w, http.StatusOK, draft)
}

type parseRequest struct {
	Text string `json:"text"`
	TZ   string `json:"tz"`
}

// ParseText: POST /expenses/parse {"text": "lunch 45k yesterday", "tz": "Asia/Tashkent"}
func (h *Handler) ParseText(w http.ResponseWriter, r *http.Request) {
	var req parseRequest
	if err := httpx.Decode(w, r, &req); err != nil {
		httpx.Error(w, http.StatusBadRequest, "invalid_json", err.Error())
		return
	}
	req.Text = strings.TrimSpace(req.Text)
	if n := utf8.RuneCountInString(req.Text); n == 0 || n > 300 {
		httpx.Error(w, http.StatusUnprocessableEntity, "validation", "text must be 1–300 characters")
		return
	}
	loc, ok := location(w, req.TZ)
	if !ok {
		return
	}

	ctx, cancel := context.WithTimeout(r.Context(), 45*time.Second)
	defer cancel()
	draft, err := h.svc.ParseText(ctx, httpx.UserID(r.Context()), req.Text, loc)
	if err != nil {
		aiError(w, r, err)
		return
	}
	httpx.JSON(w, http.StatusOK, draft)
}

type chatRequest struct {
	Messages []ChatMessage `json:"messages"`
	TZ       string        `json:"tz"`
	Lang     string        `json:"lang"`
}

// Chat: POST /chat. The answer comes back as Server-Sent Events:
//
//	event: tool   data: {"name":"get_spending_summary","from":"2026-11-01",...}
//	event: delta  data: {"text":"You spent "}
//	event: done   data: {}
//	event: error  data: {"code":"ai_failed","message":"..."}
func (h *Handler) Chat(w http.ResponseWriter, r *http.Request) {
	var req chatRequest
	if err := httpx.Decode(w, r, &req); err != nil {
		httpx.Error(w, http.StatusBadRequest, "invalid_json", err.Error())
		return
	}
	if msg := validateChat(req.Messages); msg != "" {
		httpx.Error(w, http.StatusUnprocessableEntity, "validation", msg)
		return
	}
	loc, ok := location(w, req.TZ)
	if !ok {
		return
	}

	rc := http.NewResponseController(w)
	w.Header().Set("Content-Type", "text/event-stream")
	w.Header().Set("Cache-Control", "no-cache")
	w.Header().Set("X-Accel-Buffering", "no") // stops nginx from holding the stream back
	w.WriteHeader(http.StatusOK)

	// one goroutine writes, but keep a mutex anyway: handlers tend to grow
	var mu sync.Mutex
	send := func(event string, v any) error {
		mu.Lock()
		defer mu.Unlock()
		data, _ := json.Marshal(v)
		if _, err := fmt.Fprintf(w, "event: %s\ndata: %s\n\n", event, data); err != nil {
			return err
		}
		return rc.Flush()
	}

	ctx, cancel := context.WithTimeout(r.Context(), 2*time.Minute)
	defer cancel()

	err := h.svc.Chat(ctx, httpx.UserID(r.Context()), req.Messages, loc, req.Lang,
		func(text string) error { return send("delta", map[string]string{"text": text}) },
		func(ev ToolEvent) error { return send("tool", ev) },
	)
	if err != nil {
		if r.Context().Err() != nil {
			return // the app closed the connection; nobody to tell
		}
		slog.ErrorContext(r.Context(), "chat failed", "err", err)
		code, msg := "ai_failed", "the assistant couldn't answer, try again"
		if errors.Is(err, gemini.ErrRateLimited) {
			code, msg = "ai_busy", "the assistant is busy, try again in a minute"
		}
		_ = send("error", map[string]string{"code": code, "message": msg})
		return
	}
	_ = send("done", struct{}{})
}

// Insights: GET /insights?month=2026-11&tz=Asia/Tashkent&lang=en[&refresh=1]
func (h *Handler) Insights(w http.ResponseWriter, r *http.Request) {
	q := r.URL.Query()
	month := q.Get("month")
	if _, err := time.Parse("2006-01", month); err != nil {
		httpx.Error(w, http.StatusBadRequest, "bad_query", "month must look like 2026-11")
		return
	}
	loc, ok := location(w, q.Get("tz"))
	if !ok {
		return
	}
	lang := q.Get("lang")
	if lang != "uz" && lang != "ru" {
		lang = "en"
	}
	refresh, _ := strconv.ParseBool(q.Get("refresh"))

	ctx, cancel := context.WithTimeout(r.Context(), 60*time.Second)
	defer cancel()
	ins, err := h.svc.Insights(ctx, httpx.UserID(r.Context()), month, loc, lang, refresh)
	if err != nil {
		aiError(w, r, err)
		return
	}
	httpx.JSON(w, http.StatusOK, ins)
}

func validateChat(msgs []ChatMessage) string {
	if len(msgs) == 0 || len(msgs) > 30 {
		return "send 1–30 messages"
	}
	for _, m := range msgs {
		if m.Role != "user" && m.Role != "assistant" {
			return "role must be user or assistant"
		}
		if n := utf8.RuneCountInString(m.Text); n == 0 || n > 2000 {
			return "each message must be 1–2000 characters"
		}
	}
	if msgs[len(msgs)-1].Role != "user" {
		return "the last message must be from the user"
	}
	return ""
}

func location(w http.ResponseWriter, tz string) (*time.Location, bool) {
	if tz == "" {
		return time.UTC, true
	}
	loc, err := time.LoadLocation(tz)
	if err != nil {
		httpx.Error(w, http.StatusBadRequest, "bad_query", "unknown tz, use an IANA name like Asia/Tashkent")
		return nil, false
	}
	return loc, true
}

func aiError(w http.ResponseWriter, r *http.Request, err error) {
	switch {
	case errors.Is(err, ErrNotRecognized):
		httpx.Error(w, http.StatusUnprocessableEntity, "not_recognized", "couldn't find an expense in that")
	case errors.Is(err, gemini.ErrRateLimited):
		httpx.Error(w, http.StatusServiceUnavailable, "ai_busy", "the AI is busy right now, try again in a minute")
	case errors.Is(err, context.DeadlineExceeded):
		httpx.Error(w, http.StatusGatewayTimeout, "ai_timeout", "the AI took too long, try again")
	default:
		slog.ErrorContext(r.Context(), "ai request failed", "path", r.URL.Path, "err", err)
		httpx.Error(w, http.StatusBadGateway, "ai_failed", "the AI couldn't process this, try again")
	}
}

// userLimiter keeps one token bucket per user, in memory. Fine for one server;
// with several servers you'd move this to Redis.
type userLimiter struct {
	mu    sync.Mutex
	users map[string]*limiterEntry
	every rate.Limit
	burst int
}

type limiterEntry struct {
	limiter  *rate.Limiter
	lastSeen time.Time
}

func newUserLimiter(every rate.Limit, burst int) *userLimiter {
	return &userLimiter{users: map[string]*limiterEntry{}, every: every, burst: burst}
}

func (l *userLimiter) allow(userID string) bool {
	l.mu.Lock()
	defer l.mu.Unlock()

	now := time.Now()
	e, ok := l.users[userID]
	if !ok {
		// forget users we haven't seen for an hour, so the map doesn't grow forever
		if len(l.users) > 10_000 {
			for id, old := range l.users {
				if now.Sub(old.lastSeen) > time.Hour {
					delete(l.users, id)
				}
			}
		}
		e = &limiterEntry{limiter: rate.NewLimiter(l.every, l.burst)}
		l.users[userID] = e
	}
	e.lastSeen = now
	return e.limiter.Allow()
}
