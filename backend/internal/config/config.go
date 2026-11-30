package config

import (
	"errors"
	"os"
	"strings"
	"time"
)

type Config struct {
	Port        string
	DatabaseURL string
	JWTSecret   string
	TokenTTL    time.Duration

	// AI is optional: without a key the server runs and AI routes answer 503.
	GeminiAPIKey  string
	GeminiModel   string
	GeminiBaseURL string // optional, for a proxy or a local fake in tests

	// browser origins allowed to call the API, e.g. the Flutter web build
	CORSOrigins []string
}

// Load reads settings from environment variables.
// Secrets never live in code — they come from .env locally and from the host in production.
func Load() (Config, error) {
	cfg := Config{
		Port:        getenv("PORT", "8080"),
		DatabaseURL: os.Getenv("DATABASE_URL"),
		JWTSecret:   os.Getenv("JWT_SECRET"),
		TokenTTL:    7 * 24 * time.Hour,

		GeminiAPIKey:  os.Getenv("GEMINI_API_KEY"),
		GeminiModel:   getenv("GEMINI_MODEL", "gemini-3.8-flash"),
		GeminiBaseURL: os.Getenv("GEMINI_BASE_URL"),
	}
	if v := os.Getenv("CORS_ORIGINS"); v != "" {
		cfg.CORSOrigins = strings.Split(v, ",")
	}

	if cfg.DatabaseURL == "" {
		return cfg, errors.New("DATABASE_URL is not set")
	}
	if len(cfg.JWTSecret) < 32 {
		return cfg, errors.New("JWT_SECRET must be at least 32 characters")
	}
	return cfg, nil
}

func getenv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}
