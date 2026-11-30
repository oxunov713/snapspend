package ai

import (
	"context"
	"fmt"
	"strings"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/oxunov713/snapspend/backend/internal/gemini"
)

// ToolEvent is sent to the app while the chat runs, so it can show
// "Checked 37 expenses · 1–29 Nov" above the answer.
type ToolEvent struct {
	Name         string `json:"name"`
	From         string `json:"from,omitempty"`
	To           string `json:"to,omitempty"`
	ExpenseCount int    `json:"expense_count"`
}

// toolRunner is what the chat loop needs. The real one queries Postgres;
// tests use a fake, so the loop can be tested without a database.
type toolRunner interface {
	Declarations() []gemini.FunctionDeclaration
	Run(ctx context.Context, call gemini.FunctionCall) (map[string]any, ToolEvent)
}

// dbTools answers the model's questions with real data, always for one user only.
type dbTools struct {
	db     *pgxpool.Pool
	userID string
	loc    *time.Location
}

func (t *dbTools) Declarations() []gemini.FunctionDeclaration {
	dateRange := map[string]any{
		"from": map[string]any{"type": "string", "description": "first day, YYYY-MM-DD"},
		"to":   map[string]any{"type": "string", "description": "last day (inclusive), YYYY-MM-DD"},
	}
	listProps := map[string]any{
		"category": map[string]any{"type": "string", "description": "category name to filter by"},
		"search":   map[string]any{"type": "string", "description": "text to find in merchant or note"},
		"sort":     map[string]any{"type": "string", "enum": []string{"newest", "largest"}},
		"limit":    map[string]any{"type": "integer", "description": "1-30, default 15"},
	}
	for k, v := range dateRange {
		listProps[k] = v
	}
	return []gemini.FunctionDeclaration{
		{
			Name:        "get_spending_summary",
			Description: "Totals for a date range, split by currency and category. Use it for questions like 'how much did I spend on X'.",
			Parameters:  map[string]any{"type": "object", "properties": dateRange, "required": []string{"from", "to"}},
		},
		{
			Name:        "list_expenses",
			Description: "Individual expenses in a date range, optionally filtered. Use it to find specific purchases, the biggest ones, or patterns.",
			Parameters:  map[string]any{"type": "object", "properties": listProps, "required": []string{"from", "to"}},
		},
	}
}

// Run never returns a Go error: problems go back to the model as {"error": "..."},
// so it can fix its arguments and try again.
func (t *dbTools) Run(ctx context.Context, call gemini.FunctionCall) (map[string]any, ToolEvent) {
	ev := ToolEvent{Name: call.Name}
	from, to, err := t.dates(call.Args)
	if err != nil {
		return map[string]any{"error": err.Error()}, ev
	}
	ev.From, ev.To = from.Format("2006-01-02"), to.AddDate(0, 0, -1).Format("2006-01-02")

	var result map[string]any
	switch call.Name {
	case "get_spending_summary":
		result, ev.ExpenseCount, err = t.summary(ctx, from, to)
	case "list_expenses":
		result, ev.ExpenseCount, err = t.list(ctx, from, to, call.Args)
	default:
		return map[string]any{"error": "unknown function " + call.Name}, ev
	}
	if err != nil {
		return map[string]any{"error": "could not load data"}, ev
	}
	return result, ev
}

// dates turns the inclusive YYYY-MM-DD range into [from, to) in the user's timezone.
func (t *dbTools) dates(args map[string]any) (time.Time, time.Time, error) {
	fromS, _ := args["from"].(string)
	toS, _ := args["to"].(string)
	from, err1 := time.ParseInLocation("2006-01-02", fromS, t.loc)
	to, err2 := time.ParseInLocation("2006-01-02", toS, t.loc)
	if err1 != nil || err2 != nil {
		return from, to, fmt.Errorf("from and to must be YYYY-MM-DD")
	}
	to = to.AddDate(0, 0, 1)
	if !to.After(from) || to.Sub(from) > 400*24*time.Hour {
		return from, to, fmt.Errorf("range must be 1 to 400 days")
	}
	return from, to, nil
}

func (t *dbTools) summary(ctx context.Context, from, to time.Time) (map[string]any, int, error) {
	rows, err := t.db.Query(ctx, `
		SELECT e.currency, COALESCE(c.name, 'Uncategorized'), SUM(e.amount_minor), COUNT(*)
		FROM expenses e LEFT JOIN categories c ON c.id = e.category_id
		WHERE e.user_id = $1 AND e.spent_at >= $2 AND e.spent_at < $3
		GROUP BY 1, 2 ORDER BY 1, 3 DESC`, t.userID, from, to)
	if err != nil {
		return nil, 0, err
	}
	defer rows.Close()

	type cat struct {
		Name  string  `json:"category"`
		Total float64 `json:"total"`
		Count int     `json:"count"`
	}
	byCurrency := map[string][]cat{}
	totals := map[string]float64{}
	count := 0
	for rows.Next() {
		var cur, name string
		var minor int64
		var n int
		if err := rows.Scan(&cur, &name, &minor, &n); err != nil {
			return nil, 0, err
		}
		// the model gets normal units (2567000 UZS), not minor units — fewer chances to get the maths wrong
		byCurrency[cur] = append(byCurrency[cur], cat{name, float64(minor) / 100, n})
		totals[cur] += float64(minor) / 100
		count += n
	}
	if err := rows.Err(); err != nil {
		return nil, 0, err
	}

	currencies := []map[string]any{}
	for cur, cats := range byCurrency {
		currencies = append(currencies, map[string]any{"currency": cur, "total": totals[cur], "by_category": cats})
	}
	return map[string]any{"expense_count": count, "currencies": currencies}, count, nil
}

func (t *dbTools) list(ctx context.Context, from, to time.Time, args map[string]any) (map[string]any, int, error) {
	where := []string{"e.user_id = $1", "e.spent_at >= $2", "e.spent_at < $3"}
	params := []any{t.userID, from, to}

	if c, _ := args["category"].(string); strings.TrimSpace(c) != "" {
		params = append(params, strings.TrimSpace(c))
		where = append(where, fmt.Sprintf("lower(c.name) = lower($%d)", len(params)))
	}
	if s, _ := args["search"].(string); strings.TrimSpace(s) != "" {
		// escape LIKE wildcards so a search for "100%" means the text "100%"
		esc := strings.NewReplacer(`\`, `\\`, `%`, `\%`, `_`, `\_`).Replace(strings.TrimSpace(s))
		params = append(params, esc)
		n := len(params)
		where = append(where, fmt.Sprintf(`(e.merchant ILIKE '%%' || $%d || '%%' ESCAPE '\' OR e.note ILIKE '%%' || $%d || '%%' ESCAPE '\')`, n, n))
	}

	order := "e.spent_at DESC"
	if s, _ := args["sort"].(string); s == "largest" {
		order = "e.amount_minor DESC"
	}
	limit := 15
	if l, ok := args["limit"].(float64); ok && l >= 1 && l <= 30 {
		limit = int(l)
	}

	cond := strings.Join(where, " AND ")
	var matched int
	err := t.db.QueryRow(ctx,
		`SELECT COUNT(*) FROM expenses e LEFT JOIN categories c ON c.id = e.category_id WHERE `+cond,
		params...).Scan(&matched)
	if err != nil {
		return nil, 0, err
	}

	params = append(params, limit)
	rows, err := t.db.Query(ctx, fmt.Sprintf(`
		SELECT e.spent_at, e.merchant, e.note, COALESCE(c.name, 'Uncategorized'), e.amount_minor, e.currency, e.payment_method
		FROM expenses e LEFT JOIN categories c ON c.id = e.category_id
		WHERE %s ORDER BY %s LIMIT $%d`, cond, order, len(params)), params...)
	if err != nil {
		return nil, 0, err
	}
	defer rows.Close()

	list := []map[string]any{}
	for rows.Next() {
		var at time.Time
		var merchant, note, cat, cur, pay string
		var minor int64
		if err := rows.Scan(&at, &merchant, &note, &cat, &minor, &cur, &pay); err != nil {
			return nil, 0, err
		}
		list = append(list, map[string]any{
			"date":     at.In(t.loc).Format("2006-01-02 15:04 Mon"),
			"merchant": merchant,
			"note":     note,
			"category": cat,
			"amount":   float64(minor) / 100,
			"currency": cur,
			"payment":  pay,
		})
	}
	return map[string]any{"matched": matched, "shown": len(list), "expenses": list}, matched, rows.Err()
}
