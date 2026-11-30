// Package ai holds everything that talks to Gemini: reading receipts, turning
// a short note into an expense, the spending chat and the monthly summary.
package ai

import (
	"context"
	"errors"
	"math"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/oxunov713/snapspend/backend/internal/category"
	"github.com/oxunov713/snapspend/backend/internal/gemini"
)

// ErrNotRecognized means the AI answered, but there was no expense in the input
// (a photo of a cat, or text like "hello").
var ErrNotRecognized = errors.New("no expense found in the input")

type Service struct {
	model      *gemini.Client
	db         *pgxpool.Pool
	categories *category.Store
}

func NewService(model *gemini.Client, db *pgxpool.Pool, categories *category.Store) *Service {
	return &Service{model: model, db: db, categories: categories}
}

// Draft is a filled-in expense that is NOT saved yet. The app shows it on the
// review screen; the user checks it and saves it through POST /expenses.
type Draft struct {
	Merchant      string      `json:"merchant"`
	Note          string      `json:"note"`
	AmountMinor   int64       `json:"amount_minor"`
	Currency      string      `json:"currency"`
	CategoryID    *string     `json:"category_id"`
	PaymentMethod string      `json:"payment_method"`
	SpentAt       time.Time   `json:"spent_at"`
	Source        string      `json:"source"`
	Items         []DraftItem `json:"items"`
	// fields the AI wasn't sure about: "amount", "spent_at". The app highlights them.
	Uncertain []string `json:"uncertain"`
}

type DraftItem struct {
	Name        string `json:"name"`
	AmountMinor int64  `json:"amount_minor"`
	Uncertain   bool   `json:"uncertain"`
}

func (s *Service) categoryList(ctx context.Context, userID string) ([]category.Category, []string, error) {
	cats, err := s.categories.List(ctx, userID)
	if err != nil {
		return nil, nil, err
	}
	names := make([]string, len(cats))
	for i, c := range cats {
		names[i] = c.Name
	}
	return cats, names, nil
}

// matchCategory maps the name the AI picked back to the user's category id.
func matchCategory(cats []category.Category, name string) *string {
	for _, c := range cats {
		if strings.EqualFold(c.Name, strings.TrimSpace(name)) {
			id := c.ID
			return &id
		}
	}
	return nil
}

// toMinor turns 248500.00 into 24850000. math.Round avoids 0.1+0.2 style float errors.
func toMinor(v float64) int64 {
	return int64(math.Round(v * 100))
}

func normCurrency(c string) string {
	if strings.EqualFold(strings.TrimSpace(c), "USD") {
		return "USD"
	}
	return "UZS"
}

func clip(s string, max int) string {
	s = strings.TrimSpace(s)
	if utf8.RuneCountInString(s) <= max {
		return s
	}
	return string([]rune(s)[:max])
}

func languageName(lang string) string {
	switch lang {
	case "uz":
		return "Uzbek (Latin script)"
	case "ru":
		return "Russian"
	default:
		return "English"
	}
}

func uniqueStrings(in []string) []string {
	seen := map[string]bool{}
	out := []string{}
	for _, s := range in {
		if !seen[s] {
			seen[s] = true
			out = append(out, s)
		}
	}
	return out
}
