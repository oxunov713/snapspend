package ai

import (
	"context"
	"fmt"
	"strings"
	"time"

	"github.com/oxunov713/snapspend/backend/internal/category"
	"github.com/oxunov713/snapspend/backend/internal/gemini"
)

const parsePrompt = `You turn a short note about a purchase into an expense record.
The note can be in Uzbek, Russian or English and is usually shorthand.

Amounts:
- "45k", "45 ming", "45 тыс" = 45000; "1.2m", "1,2 mln", "1.2 млн" = 1200000.
- "$", "dollar", "долл", "USD" means USD; otherwise UZS.
Dates:
- The user tells you today's date. Resolve words like "yesterday", "kecha", "вчера",
  "on Monday", "dushanba" against it. No date mentioned means today. Answer as YYYY-MM-DD.
Other fields:
- merchant: a shop, brand or service name if one is mentioned, else "".
- note: a short description in the user's words, e.g. "lunch with team".
- category: the single best match from the user's list.
- payment_method: "cash" or "card" if the note says so, else "unknown".
If the note is not about money spent, set is_expense=false.`

type textAI struct {
	IsExpense     bool    `json:"is_expense"`
	Amount        float64 `json:"amount"`
	Currency      string  `json:"currency"`
	Merchant      string  `json:"merchant"`
	Note          string  `json:"note"`
	Category      string  `json:"category"`
	Date          string  `json:"date"`
	PaymentMethod string  `json:"payment_method"`
}

func textSchema(categoryNames []string) map[string]any {
	return map[string]any{
		"type": "object",
		"properties": map[string]any{
			"is_expense":     map[string]any{"type": "boolean"},
			"amount":         map[string]any{"type": "number", "minimum": 0},
			"currency":       map[string]any{"type": "string", "enum": []string{"UZS", "USD"}},
			"merchant":       map[string]any{"type": "string"},
			"note":           map[string]any{"type": "string"},
			"category":       map[string]any{"type": "string", "enum": categoryNames},
			"date":           map[string]any{"type": "string", "format": "date"},
			"payment_method": map[string]any{"type": "string", "enum": []string{"cash", "card", "unknown"}},
		},
		"required": []string{"is_expense", "amount", "currency", "merchant", "note", "category", "date", "payment_method"},
	}
}

// ParseText turns "lunch 45k yesterday" into a draft expense.
func (s *Service) ParseText(ctx context.Context, userID, text string, loc *time.Location) (Draft, error) {
	cats, names, err := s.categoryList(ctx, userID)
	if err != nil {
		return Draft{}, err
	}
	now := time.Now().In(loc)

	req := gemini.Request{
		SystemInstruction: gemini.SystemText(parsePrompt),
		Contents: []gemini.Content{gemini.UserText(fmt.Sprintf(
			"Today is %s (%s).\nCategories: %s.\nNote: %s",
			now.Format("2006-01-02"), now.Weekday(), strings.Join(names, ", "), text,
		))},
	}

	var out textAI
	if err := s.model.GenerateJSON(ctx, req, textSchema(names), &out); err != nil {
		return Draft{}, err
	}
	return textDraft(out, cats, loc, now)
}

func textDraft(out textAI, cats []category.Category, loc *time.Location, now time.Time) (Draft, error) {
	if !out.IsExpense || out.Amount <= 0 {
		return Draft{}, ErrNotRecognized
	}

	d := Draft{
		Merchant:      clip(out.Merchant, 120),
		Note:          clip(out.Note, 500),
		AmountMinor:   toMinor(out.Amount),
		Currency:      normCurrency(out.Currency),
		CategoryID:    matchCategory(cats, out.Category),
		PaymentMethod: "card",
		SpentAt:       now,
		Source:        "ai_text",
		Items:         []DraftItem{},
		Uncertain:     []string{},
	}
	if out.PaymentMethod == "cash" {
		d.PaymentMethod = "cash"
	}

	day, err := time.ParseInLocation("2006-01-02", out.Date, loc)
	switch {
	case err != nil || day.After(now):
		d.Uncertain = append(d.Uncertain, "spent_at")
	case sameDay(day, now):
		// today: keep the current time
	default:
		// an earlier day without a time: noon is a neutral guess
		d.SpentAt = time.Date(day.Year(), day.Month(), day.Day(), 12, 0, 0, 0, loc)
	}
	return d, nil
}

func sameDay(a, b time.Time) bool {
	ay, am, ad := a.Date()
	by, bm, bd := b.Date()
	return ay == by && am == bm && ad == bd
}
