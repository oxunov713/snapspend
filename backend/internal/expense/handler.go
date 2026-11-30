package expense

import (
	"context"
	"errors"
	"net/http"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/oxunov713/snapspend/backend/internal/httpx"
)

// The handler only needs to ask "does this category belong to the user?".
// Asking for a small interface instead of *category.Store keeps the packages loosely tied
// and makes the handler easy to test with a fake.
type categoryChecker interface {
	Exists(ctx context.Context, userID, id string) (bool, error)
}

type Handler struct {
	store      *Store
	categories categoryChecker
}

func NewHandler(store *Store, categories categoryChecker) *Handler {
	return &Handler{store: store, categories: categories}
}

func (h *Handler) Create(w http.ResponseWriter, r *http.Request) {
	in, ok := h.readInput(w, r)
	if !ok {
		return
	}
	e, created, err := h.store.Create(r.Context(), httpx.UserID(r.Context()), in)
	if err != nil {
		httpx.ServerError(w, r, err)
		return
	}
	status := http.StatusOK
	if created {
		status = http.StatusCreated
	}
	httpx.JSON(w, status, e)
}

func (h *Handler) Get(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if !httpx.IsUUID(id) {
		httpx.Error(w, http.StatusNotFound, "not_found", "expense not found")
		return
	}
	e, err := h.store.Get(r.Context(), httpx.UserID(r.Context()), id)
	switch {
	case errors.Is(err, ErrNotFound):
		httpx.Error(w, http.StatusNotFound, "not_found", "expense not found")
	case err != nil:
		httpx.ServerError(w, r, err)
	default:
		httpx.JSON(w, http.StatusOK, e)
	}
}

// List supports ?month=2026-11&tz=Asia/Tashkent or ?from=...&to=... (RFC 3339),
// plus ?category_id=, ?limit= (default 50, max 200) and ?offset=.
func (h *Handler) List(w http.ResponseWriter, r *http.Request) {
	q := r.URL.Query()
	f := Filter{Limit: 50}

	from, to, err := parsePeriod(q.Get("month"), q.Get("tz"), q.Get("from"), q.Get("to"))
	if err != nil {
		httpx.Error(w, http.StatusBadRequest, "bad_query", err.Error())
		return
	}
	f.From, f.To = from, to

	if c := q.Get("category_id"); c != "" {
		if !httpx.IsUUID(c) {
			httpx.Error(w, http.StatusBadRequest, "bad_query", "category_id must be a uuid")
			return
		}
		f.CategoryID = &c
	}
	if v := q.Get("limit"); v != "" {
		n, err := strconv.Atoi(v)
		if err != nil || n < 1 || n > 200 {
			httpx.Error(w, http.StatusBadRequest, "bad_query", "limit must be between 1 and 200")
			return
		}
		f.Limit = n
	}
	if v := q.Get("offset"); v != "" {
		n, err := strconv.Atoi(v)
		if err != nil || n < 0 {
			httpx.Error(w, http.StatusBadRequest, "bad_query", "offset must be 0 or more")
			return
		}
		f.Offset = n
	}

	list, err := h.store.List(r.Context(), httpx.UserID(r.Context()), f)
	if err != nil {
		httpx.ServerError(w, r, err)
		return
	}
	httpx.JSON(w, http.StatusOK, map[string]any{"expenses": list})
}

func (h *Handler) Update(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if !httpx.IsUUID(id) {
		httpx.Error(w, http.StatusNotFound, "not_found", "expense not found")
		return
	}
	in, ok := h.readInput(w, r)
	if !ok {
		return
	}
	e, err := h.store.Update(r.Context(), httpx.UserID(r.Context()), id, in)
	switch {
	case errors.Is(err, ErrNotFound):
		httpx.Error(w, http.StatusNotFound, "not_found", "expense not found")
	case err != nil:
		httpx.ServerError(w, r, err)
	default:
		httpx.JSON(w, http.StatusOK, e)
	}
}

func (h *Handler) Delete(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if !httpx.IsUUID(id) {
		httpx.Error(w, http.StatusNotFound, "not_found", "expense not found")
		return
	}
	err := h.store.Delete(r.Context(), httpx.UserID(r.Context()), id)
	switch {
	case errors.Is(err, ErrNotFound):
		httpx.Error(w, http.StatusNotFound, "not_found", "expense not found")
	case err != nil:
		httpx.ServerError(w, r, err)
	default:
		w.WriteHeader(http.StatusNoContent)
	}
}

// Stats: GET /stats?month=2026-11&tz=Asia/Tashkent. The month is required here.
func (h *Handler) Stats(w http.ResponseWriter, r *http.Request) {
	q := r.URL.Query()
	if q.Get("month") == "" {
		httpx.Error(w, http.StatusBadRequest, "bad_query", "month is required, e.g. 2026-11")
		return
	}
	from, to, err := parsePeriod(q.Get("month"), q.Get("tz"), "", "")
	if err != nil {
		httpx.Error(w, http.StatusBadRequest, "bad_query", err.Error())
		return
	}
	stats, err := h.store.Stats(r.Context(), httpx.UserID(r.Context()), *from, *to)
	if err != nil {
		httpx.ServerError(w, r, err)
		return
	}
	httpx.JSON(w, http.StatusOK, map[string]any{
		"month":      q.Get("month"),
		"from":       from,
		"to":         to,
		"currencies": stats,
	})
}

// readInput decodes and validates the body. On failure it has already written the response.
func (h *Handler) readInput(w http.ResponseWriter, r *http.Request) (Input, bool) {
	var in Input
	if err := httpx.Decode(w, r, &in); err != nil {
		httpx.Error(w, http.StatusBadRequest, "invalid_json", err.Error())
		return in, false
	}

	in.Currency = strings.ToUpper(strings.TrimSpace(in.Currency))
	in.Merchant = strings.TrimSpace(in.Merchant)
	in.Note = strings.TrimSpace(in.Note)
	if in.PaymentMethod == "" {
		in.PaymentMethod = "card"
	}
	if in.Source == "" {
		in.Source = "manual"
	}
	if in.CategoryID != nil && *in.CategoryID == "" {
		in.CategoryID = nil
	}

	if msg := validate(in); msg != "" {
		httpx.Error(w, http.StatusUnprocessableEntity, "validation", msg)
		return in, false
	}

	if in.CategoryID != nil {
		ok, err := h.categories.Exists(r.Context(), httpx.UserID(r.Context()), *in.CategoryID)
		if err != nil {
			httpx.ServerError(w, r, err)
			return in, false
		}
		if !ok {
			httpx.Error(w, http.StatusUnprocessableEntity, "validation", "category not found")
			return in, false
		}
	}
	return in, true
}

func validate(in Input) string {
	switch {
	case in.AmountMinor <= 0:
		return "amount_minor must be greater than 0"
	case in.AmountMinor > 100_000_000_000_000:
		return "amount_minor is too large"
	case in.Currency != "UZS" && in.Currency != "USD":
		return "currency must be UZS or USD"
	case in.PaymentMethod != "cash" && in.PaymentMethod != "card":
		return "payment_method must be cash or card"
	case in.Source != "manual" && in.Source != "receipt" && in.Source != "ai_text":
		return "source must be manual, receipt or ai_text"
	case in.SpentAt.IsZero():
		return "spent_at is required"
	case in.SpentAt.After(time.Now().Add(24 * time.Hour)):
		return "spent_at can't be in the future"
	case utf8.RuneCountInString(in.Merchant) > 120:
		return "merchant is too long"
	case utf8.RuneCountInString(in.Note) > 500:
		return "note is too long"
	case in.CategoryID != nil && !httpx.IsUUID(*in.CategoryID):
		return "category_id must be a uuid"
	case in.ClientID != nil && !httpx.IsUUID(*in.ClientID):
		return "client_id must be a uuid"
	}
	return ""
}

// parsePeriod turns ?month=2026-11 (in the user's timezone) or ?from/&to into a time range.
// The timezone matters: in Tashkent, November starts 5 hours before it does in UTC.
func parsePeriod(month, tz, from, to string) (*time.Time, *time.Time, error) {
	if month != "" {
		loc := time.UTC
		if tz != "" {
			l, err := time.LoadLocation(tz)
			if err != nil {
				return nil, nil, errors.New("unknown tz, use an IANA name like Asia/Tashkent")
			}
			loc = l
		}
		start, err := time.ParseInLocation("2006-01", month, loc)
		if err != nil {
			return nil, nil, errors.New("month must look like 2026-11")
		}
		end := start.AddDate(0, 1, 0)
		return &start, &end, nil
	}

	var f, t *time.Time
	if from != "" {
		v, err := time.Parse(time.RFC3339, from)
		if err != nil {
			return nil, nil, errors.New("from must be RFC 3339, e.g. 2026-11-01T00:00:00+05:00")
		}
		f = &v
	}
	if to != "" {
		v, err := time.Parse(time.RFC3339, to)
		if err != nil {
			return nil, nil, errors.New("to must be RFC 3339, e.g. 2026-12-01T00:00:00+05:00")
		}
		t = &v
	}
	return f, t, nil
}
