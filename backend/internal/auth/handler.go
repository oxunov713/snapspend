package auth

import (
	"errors"
	"net/http"
	"net/mail"
	"strings"
	"time"
	"unicode/utf8"

	"golang.org/x/crypto/bcrypt"

	"github.com/oxunov713/snapspend/backend/internal/httpx"
)

// A real bcrypt hash of a random string. Login compares against it when the email
// doesn't exist, so "wrong email" and "wrong password" take the same time to answer.
var dummyHash, _ = bcrypt.GenerateFromPassword([]byte("not-a-real-password"), bcrypt.DefaultCost)

type Handler struct {
	users  *Store
	tokens *Tokens
}

func NewHandler(users *Store, tokens *Tokens) *Handler {
	return &Handler{users: users, tokens: tokens}
}

type registerRequest struct {
	Email    string `json:"email"`
	Password string `json:"password"`
	Name     string `json:"name"`
}

type loginRequest struct {
	Email    string `json:"email"`
	Password string `json:"password"`
}

type authResponse struct {
	Token     string    `json:"token"`
	ExpiresAt time.Time `json:"expires_at"`
	User      User      `json:"user"`
}

func (h *Handler) Register(w http.ResponseWriter, r *http.Request) {
	var req registerRequest
	if err := httpx.Decode(w, r, &req); err != nil {
		httpx.Error(w, http.StatusBadRequest, "invalid_json", err.Error())
		return
	}
	req.Email = strings.ToLower(strings.TrimSpace(req.Email))
	req.Name = strings.TrimSpace(req.Name)

	if addr, err := mail.ParseAddress(req.Email); err != nil || addr.Address != req.Email {
		httpx.Error(w, http.StatusUnprocessableEntity, "validation", "enter a valid email")
		return
	}
	// bcrypt only looks at the first 72 bytes, so longer passwords would be silently cut.
	if len(req.Password) < 8 || len(req.Password) > 72 {
		httpx.Error(w, http.StatusUnprocessableEntity, "validation", "password must be 8–72 characters")
		return
	}
	if utf8.RuneCountInString(req.Name) > 60 {
		httpx.Error(w, http.StatusUnprocessableEntity, "validation", "name is too long")
		return
	}

	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		httpx.ServerError(w, r, err)
		return
	}

	user, err := h.users.Create(r.Context(), req.Email, req.Name, string(hash))
	if errors.Is(err, ErrEmailTaken) {
		httpx.Error(w, http.StatusConflict, "email_taken", "this email is already registered")
		return
	}
	if err != nil {
		httpx.ServerError(w, r, err)
		return
	}
	h.respondWithToken(w, r, http.StatusCreated, user)
}

func (h *Handler) Login(w http.ResponseWriter, r *http.Request) {
	var req loginRequest
	if err := httpx.Decode(w, r, &req); err != nil {
		httpx.Error(w, http.StatusBadRequest, "invalid_json", err.Error())
		return
	}

	user, hash, err := h.users.ByEmail(r.Context(), strings.TrimSpace(req.Email))
	if err != nil && !errors.Is(err, ErrNotFound) {
		httpx.ServerError(w, r, err)
		return
	}
	if errors.Is(err, ErrNotFound) {
		_ = bcrypt.CompareHashAndPassword(dummyHash, []byte(req.Password))
		httpx.Error(w, http.StatusUnauthorized, "invalid_credentials", "wrong email or password")
		return
	}
	if bcrypt.CompareHashAndPassword([]byte(hash), []byte(req.Password)) != nil {
		httpx.Error(w, http.StatusUnauthorized, "invalid_credentials", "wrong email or password")
		return
	}
	h.respondWithToken(w, r, http.StatusOK, user)
}

func (h *Handler) Me(w http.ResponseWriter, r *http.Request) {
	user, err := h.users.ByID(r.Context(), httpx.UserID(r.Context()))
	if errors.Is(err, ErrNotFound) {
		// valid token, but the account is gone
		httpx.Error(w, http.StatusUnauthorized, "unauthorized", "account no longer exists")
		return
	}
	if err != nil {
		httpx.ServerError(w, r, err)
		return
	}
	httpx.JSON(w, http.StatusOK, user)
}

func (h *Handler) respondWithToken(w http.ResponseWriter, r *http.Request, status int, user User) {
	token, exp, err := h.tokens.Issue(user.ID)
	if err != nil {
		httpx.ServerError(w, r, err)
		return
	}
	httpx.JSON(w, status, authResponse{Token: token, ExpiresAt: exp, User: user})
}
