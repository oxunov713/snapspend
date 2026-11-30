package expense

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

var ErrNotFound = errors.New("expense not found")

type Expense struct {
	ID            string    `json:"id"`
	ClientID      *string   `json:"client_id"`
	CategoryID    *string   `json:"category_id"`
	AmountMinor   int64     `json:"amount_minor"`
	Currency      string    `json:"currency"`
	Merchant      string    `json:"merchant"`
	Note          string    `json:"note"`
	PaymentMethod string    `json:"payment_method"`
	Source        string    `json:"source"`
	SpentAt       time.Time `json:"spent_at"`
	CreatedAt     time.Time `json:"created_at"`
	UpdatedAt     time.Time `json:"updated_at"`
}

// Input is what the app sends for create and update (PUT replaces the whole expense).
type Input struct {
	ClientID      *string   `json:"client_id"`
	CategoryID    *string   `json:"category_id"`
	AmountMinor   int64     `json:"amount_minor"`
	Currency      string    `json:"currency"`
	Merchant      string    `json:"merchant"`
	Note          string    `json:"note"`
	PaymentMethod string    `json:"payment_method"`
	Source        string    `json:"source"`
	SpentAt       time.Time `json:"spent_at"`
}

type Filter struct {
	From, To   *time.Time
	CategoryID *string
	Limit      int
	Offset     int
}

const columns = `id, client_id, category_id, amount_minor, currency, merchant, note,
	payment_method, source, spent_at, created_at, updated_at`

func scan(row pgx.Row) (Expense, error) {
	var e Expense
	err := row.Scan(&e.ID, &e.ClientID, &e.CategoryID, &e.AmountMinor, &e.Currency, &e.Merchant,
		&e.Note, &e.PaymentMethod, &e.Source, &e.SpentAt, &e.CreatedAt, &e.UpdatedAt)
	return e, err
}

type Store struct {
	db *pgxpool.Pool
}

func NewStore(db *pgxpool.Pool) *Store {
	return &Store{db: db}
}

// Create saves a new expense. If the app retries with the same client_id
// (say the network dropped after the save), we return the existing row instead
// of making a duplicate. created tells the handler whether to answer 201 or 200.
func (s *Store) Create(ctx context.Context, userID string, in Input) (e Expense, created bool, err error) {
	row := s.db.QueryRow(ctx, `
		INSERT INTO expenses (user_id, client_id, category_id, amount_minor, currency, merchant,
			note, payment_method, source, spent_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
		ON CONFLICT (user_id, client_id) WHERE client_id IS NOT NULL DO NOTHING
		RETURNING `+columns,
		userID, in.ClientID, in.CategoryID, in.AmountMinor, in.Currency, in.Merchant,
		in.Note, in.PaymentMethod, in.Source, in.SpentAt)

	e, err = scan(row)
	if err == nil {
		return e, true, nil
	}
	if !errors.Is(err, pgx.ErrNoRows) || in.ClientID == nil {
		return e, false, err
	}

	// DO NOTHING returned no row, so this client_id was already saved
	row = s.db.QueryRow(ctx,
		`SELECT `+columns+` FROM expenses WHERE user_id = $1 AND client_id = $2`, userID, *in.ClientID)
	e, err = scan(row)
	return e, false, err
}

func (s *Store) Get(ctx context.Context, userID, id string) (Expense, error) {
	row := s.db.QueryRow(ctx, `SELECT `+columns+` FROM expenses WHERE id = $1 AND user_id = $2`, id, userID)
	e, err := scan(row)
	if errors.Is(err, pgx.ErrNoRows) {
		return e, ErrNotFound
	}
	return e, err
}

// List builds the WHERE clause from the filters that are set.
// Values always go in as $1, $2... — never glued into the SQL string — so there's no SQL injection.
func (s *Store) List(ctx context.Context, userID string, f Filter) ([]Expense, error) {
	where := []string{"user_id = $1"}
	args := []any{userID}

	add := func(cond string, v any) {
		args = append(args, v)
		where = append(where, fmt.Sprintf(cond, len(args)))
	}
	if f.From != nil {
		add("spent_at >= $%d", *f.From)
	}
	if f.To != nil {
		add("spent_at < $%d", *f.To)
	}
	if f.CategoryID != nil {
		add("category_id = $%d", *f.CategoryID)
	}

	args = append(args, f.Limit, f.Offset)
	query := fmt.Sprintf(`SELECT %s FROM expenses WHERE %s ORDER BY spent_at DESC, id LIMIT $%d OFFSET $%d`,
		columns, strings.Join(where, " AND "), len(args)-1, len(args))

	rows, err := s.db.Query(ctx, query, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	list := []Expense{}
	for rows.Next() {
		e, err := scan(rows)
		if err != nil {
			return nil, err
		}
		list = append(list, e)
	}
	return list, rows.Err()
}

func (s *Store) Update(ctx context.Context, userID, id string, in Input) (Expense, error) {
	row := s.db.QueryRow(ctx, `
		UPDATE expenses SET
			category_id = $3, amount_minor = $4, currency = $5, merchant = $6, note = $7,
			payment_method = $8, source = $9, spent_at = $10, updated_at = now()
		WHERE id = $1 AND user_id = $2
		RETURNING `+columns,
		id, userID, in.CategoryID, in.AmountMinor, in.Currency, in.Merchant, in.Note,
		in.PaymentMethod, in.Source, in.SpentAt)
	e, err := scan(row)
	if errors.Is(err, pgx.ErrNoRows) {
		return e, ErrNotFound
	}
	return e, err
}

func (s *Store) Delete(ctx context.Context, userID, id string) error {
	tag, err := s.db.Exec(ctx, `DELETE FROM expenses WHERE id = $1 AND user_id = $2`, id, userID)
	if err != nil {
		return err
	}
	if tag.RowsAffected() == 0 {
		return ErrNotFound
	}
	return nil
}

type CategoryTotal struct {
	CategoryID *string `json:"category_id"`
	Name       string  `json:"name"`
	Color      string  `json:"color"`
	TotalMinor int64   `json:"total_minor"`
	Count      int     `json:"count"`
}

// CurrencyStats keeps UZS and USD apart: adding them together would need an exchange rate.
type CurrencyStats struct {
	Currency   string          `json:"currency"`
	TotalMinor int64           `json:"total_minor"`
	Count      int             `json:"count"`
	Categories []CategoryTotal `json:"categories"`
}

// Stats sums one period per currency and category in a single query; Go just groups the rows.
func (s *Store) Stats(ctx context.Context, userID string, from, to time.Time) ([]CurrencyStats, error) {
	rows, err := s.db.Query(ctx, `
		SELECT e.currency, e.category_id,
		       COALESCE(c.name, 'Uncategorized'), COALESCE(c.color, '#AEB5C0'),
		       SUM(e.amount_minor), COUNT(*)
		FROM expenses e
		LEFT JOIN categories c ON c.id = e.category_id
		WHERE e.user_id = $1 AND e.spent_at >= $2 AND e.spent_at < $3
		GROUP BY e.currency, e.category_id, c.name, c.color
		ORDER BY e.currency, SUM(e.amount_minor) DESC`,
		userID, from, to)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	result := []CurrencyStats{}
	for rows.Next() {
		var currency string
		var ct CategoryTotal
		if err := rows.Scan(&currency, &ct.CategoryID, &ct.Name, &ct.Color, &ct.TotalMinor, &ct.Count); err != nil {
			return nil, err
		}
		// rows come sorted by currency, so a new currency always starts a new group
		if len(result) == 0 || result[len(result)-1].Currency != currency {
			result = append(result, CurrencyStats{Currency: currency, Categories: []CategoryTotal{}})
		}
		cur := &result[len(result)-1]
		cur.TotalMinor += ct.TotalMinor
		cur.Count += ct.Count
		cur.Categories = append(cur.Categories, ct)
	}
	return result, rows.Err()
}
