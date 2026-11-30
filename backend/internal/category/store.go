package category

import (
	"context"
	"errors"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgxpool"
)

var (
	ErrNotFound  = errors.New("category not found")
	ErrNameTaken = errors.New("category name already exists")
)

type Category struct {
	ID        string    `json:"id"`
	Name      string    `json:"name"`
	Color     string    `json:"color"`
	Icon      string    `json:"icon"`
	IsDefault bool      `json:"is_default"`
	CreatedAt time.Time `json:"created_at"`
}

// Every new user starts with these. Icon names are keys the app maps to its own icons.
var defaults = []struct{ name, color, icon string }{
	{"Groceries", "#4F7BFF", "cart"},
	{"Food", "#F2A541", "utensils"},
	{"Transport", "#9FB6FF", "car"},
	{"Bills", "#F7D29A", "receipt"},
	{"Shopping", "#7C8CA8", "bag"},
	{"Health", "#6FA3A0", "heart"},
	{"Fun", "#C49AE0", "sparkles"},
	{"Other", "#AEB5C0", "tag"},
}

// SeedDefaults runs inside the register transaction: if seeding fails, the user isn't created either.
func SeedDefaults(ctx context.Context, tx pgx.Tx, userID string) error {
	for _, d := range defaults {
		_, err := tx.Exec(ctx,
			// clock_timestamp() moves on inside the transaction (now() doesn't), so ORDER BY created_at keeps this order
			`INSERT INTO categories (user_id, name, color, icon, is_default, created_at) VALUES ($1, $2, $3, $4, true, clock_timestamp())`,
			userID, d.name, d.color, d.icon,
		)
		if err != nil {
			return err
		}
	}
	return nil
}

const columns = `id, name, color, icon, is_default, created_at`

func scan(row pgx.Row) (Category, error) {
	var c Category
	err := row.Scan(&c.ID, &c.Name, &c.Color, &c.Icon, &c.IsDefault, &c.CreatedAt)
	return c, err
}

type Store struct {
	db *pgxpool.Pool
}

func NewStore(db *pgxpool.Pool) *Store {
	return &Store{db: db}
}

func (s *Store) List(ctx context.Context, userID string) ([]Category, error) {
	rows, err := s.db.Query(ctx,
		`SELECT `+columns+` FROM categories WHERE user_id = $1 ORDER BY is_default DESC, created_at`, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	list := []Category{}
	for rows.Next() {
		c, err := scan(rows)
		if err != nil {
			return nil, err
		}
		list = append(list, c)
	}
	return list, rows.Err()
}

func (s *Store) Create(ctx context.Context, userID, name, color, icon string) (Category, error) {
	row := s.db.QueryRow(ctx,
		`INSERT INTO categories (user_id, name, color, icon) VALUES ($1, $2, $3, $4) RETURNING `+columns,
		userID, name, color, icon)
	c, err := scan(row)
	if isUniqueViolation(err) {
		return c, ErrNameTaken
	}
	return c, err
}

// Update changes only the fields that aren't nil. COALESCE($2, name) keeps the old value when $2 is NULL.
func (s *Store) Update(ctx context.Context, userID, id string, name, color, icon *string) (Category, error) {
	row := s.db.QueryRow(ctx, `
		UPDATE categories
		SET name = COALESCE($3, name), color = COALESCE($4, color), icon = COALESCE($5, icon)
		WHERE id = $1 AND user_id = $2
		RETURNING `+columns,
		id, userID, name, color, icon)
	c, err := scan(row)
	switch {
	case errors.Is(err, pgx.ErrNoRows):
		return c, ErrNotFound
	case isUniqueViolation(err):
		return c, ErrNameTaken
	}
	return c, err
}

// Delete removes the category. Its expenses stay and become uncategorized (ON DELETE SET NULL).
func (s *Store) Delete(ctx context.Context, userID, id string) error {
	tag, err := s.db.Exec(ctx, `DELETE FROM categories WHERE id = $1 AND user_id = $2`, id, userID)
	if err != nil {
		return err
	}
	if tag.RowsAffected() == 0 {
		return ErrNotFound
	}
	return nil
}

// Exists is used by the expense handler: you can't attach someone else's category to your expense.
func (s *Store) Exists(ctx context.Context, userID, id string) (bool, error) {
	var ok bool
	err := s.db.QueryRow(ctx,
		`SELECT EXISTS (SELECT 1 FROM categories WHERE id = $1 AND user_id = $2)`, id, userID,
	).Scan(&ok)
	return ok, err
}

func isUniqueViolation(err error) bool {
	var pgErr *pgconn.PgError
	return errors.As(err, &pgErr) && pgErr.Code == "23505"
}
