package category

import (
	"errors"
	"net/http"
	"regexp"
	"strings"
	"unicode/utf8"

	"github.com/oxunov713/snapspend/backend/internal/httpx"
)

var colorRe = regexp.MustCompile(`^#[0-9A-Fa-f]{6}$`)

type Handler struct {
	store *Store
}

func NewHandler(store *Store) *Handler {
	return &Handler{store: store}
}

type createRequest struct {
	Name  string `json:"name"`
	Color string `json:"color"`
	Icon  string `json:"icon"`
}

// Pointers tell "not sent" (nil) apart from "sent". Only sent fields get updated.
type updateRequest struct {
	Name  *string `json:"name"`
	Color *string `json:"color"`
	Icon  *string `json:"icon"`
}

func (h *Handler) List(w http.ResponseWriter, r *http.Request) {
	list, err := h.store.List(r.Context(), httpx.UserID(r.Context()))
	if err != nil {
		httpx.ServerError(w, r, err)
		return
	}
	httpx.JSON(w, http.StatusOK, map[string]any{"categories": list})
}

func (h *Handler) Create(w http.ResponseWriter, r *http.Request) {
	var req createRequest
	if err := httpx.Decode(w, r, &req); err != nil {
		httpx.Error(w, http.StatusBadRequest, "invalid_json", err.Error())
		return
	}
	req.Name = strings.TrimSpace(req.Name)
	if req.Color == "" {
		req.Color = "#7C8CA8"
	}
	if req.Icon == "" {
		req.Icon = "tag"
	}
	if msg := validate(&req.Name, &req.Color, &req.Icon); msg != "" {
		httpx.Error(w, http.StatusUnprocessableEntity, "validation", msg)
		return
	}

	c, err := h.store.Create(r.Context(), httpx.UserID(r.Context()), req.Name, req.Color, req.Icon)
	if errors.Is(err, ErrNameTaken) {
		httpx.Error(w, http.StatusConflict, "name_taken", "you already have a category with this name")
		return
	}
	if err != nil {
		httpx.ServerError(w, r, err)
		return
	}
	httpx.JSON(w, http.StatusCreated, c)
}

func (h *Handler) Update(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if !httpx.IsUUID(id) {
		httpx.Error(w, http.StatusNotFound, "not_found", "category not found")
		return
	}
	var req updateRequest
	if err := httpx.Decode(w, r, &req); err != nil {
		httpx.Error(w, http.StatusBadRequest, "invalid_json", err.Error())
		return
	}
	if req.Name != nil {
		trimmed := strings.TrimSpace(*req.Name)
		req.Name = &trimmed
	}
	if msg := validate(req.Name, req.Color, req.Icon); msg != "" {
		httpx.Error(w, http.StatusUnprocessableEntity, "validation", msg)
		return
	}

	c, err := h.store.Update(r.Context(), httpx.UserID(r.Context()), id, req.Name, req.Color, req.Icon)
	switch {
	case errors.Is(err, ErrNotFound):
		httpx.Error(w, http.StatusNotFound, "not_found", "category not found")
	case errors.Is(err, ErrNameTaken):
		httpx.Error(w, http.StatusConflict, "name_taken", "you already have a category with this name")
	case err != nil:
		httpx.ServerError(w, r, err)
	default:
		httpx.JSON(w, http.StatusOK, c)
	}
}

func (h *Handler) Delete(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if !httpx.IsUUID(id) {
		httpx.Error(w, http.StatusNotFound, "not_found", "category not found")
		return
	}
	err := h.store.Delete(r.Context(), httpx.UserID(r.Context()), id)
	switch {
	case errors.Is(err, ErrNotFound):
		httpx.Error(w, http.StatusNotFound, "not_found", "category not found")
	case err != nil:
		httpx.ServerError(w, r, err)
	default:
		w.WriteHeader(http.StatusNoContent)
	}
}

// validate checks only the fields that are present (non-nil) and returns "" when all is fine.
func validate(name, color, icon *string) string {
	if name != nil {
		n := utf8.RuneCountInString(*name)
		if n == 0 || n > 32 {
			return "name must be 1–32 characters"
		}
	}
	if color != nil && !colorRe.MatchString(*color) {
		return "color must look like #2F5BEA"
	}
	if icon != nil && (len(*icon) == 0 || len(*icon) > 32) {
		return "icon must be 1–32 characters"
	}
	return ""
}
