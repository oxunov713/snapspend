package gemini

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestGenerateJSON(t *testing.T) {
	var got Request
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/models/test-model:generateContent" {
			t.Errorf("unexpected path %s", r.URL.Path)
		}
		if r.Header.Get("x-goog-api-key") != "secret" {
			t.Errorf("api key header missing")
		}
		_ = json.NewDecoder(r.Body).Decode(&got)
		fmt.Fprint(w, `{"candidates":[{"content":{"role":"model","parts":[{"text":"{\"total\": 248500, \"merchant\": \"Korzinka\"}"}]}}]}`)
	}))
	defer srv.Close()

	c := New("secret", "test-model").WithBaseURL(srv.URL)
	var out struct {
		Total    float64 `json:"total"`
		Merchant string  `json:"merchant"`
	}
	schema := map[string]any{"type": "object"}
	if err := c.GenerateJSON(context.Background(), Request{Contents: []Content{UserText("hi")}}, schema, &out); err != nil {
		t.Fatal(err)
	}
	if out.Total != 248500 || out.Merchant != "Korzinka" {
		t.Fatalf("got %+v", out)
	}
	if got.GenerationConfig == nil || got.GenerationConfig.ResponseMimeType != "application/json" {
		t.Fatalf("json mode not requested: %+v", got.GenerationConfig)
	}
}

func TestGenerateRetriesOnce(t *testing.T) {
	calls := 0
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		calls++
		if calls == 1 {
			w.WriteHeader(http.StatusTooManyRequests)
			fmt.Fprint(w, `{"error":{"message":"slow down"}}`)
			return
		}
		fmt.Fprint(w, `{"candidates":[{"content":{"parts":[{"text":"ok"}]}}]}`)
	}))
	defer srv.Close()

	resp, err := New("k", "m").WithBaseURL(srv.URL).Generate(context.Background(), Request{})
	if err != nil {
		t.Fatal(err)
	}
	if resp.Text() != "ok" || calls != 2 {
		t.Fatalf("text=%q calls=%d", resp.Text(), calls)
	}
}

func TestAPIError(t *testing.T) {
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusBadRequest)
		fmt.Fprint(w, `{"error":{"message":"API key not valid"}}`)
	}))
	defer srv.Close()

	_, err := New("bad", "m").WithBaseURL(srv.URL).Generate(context.Background(), Request{})
	var apiErr *APIError
	if !errors.As(err, &apiErr) || apiErr.Status != 400 || apiErr.Message != "API key not valid" {
		t.Fatalf("got %v", err)
	}
}

func TestStream(t *testing.T) {
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.RawQuery != "alt=sse" {
			t.Errorf("expected alt=sse, got %q", r.URL.RawQuery)
		}
		w.Header().Set("Content-Type", "text/event-stream")
		fmt.Fprint(w, "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"text\":\"You spent \"}]}}]}\r\n\r\n")
		fmt.Fprint(w, "data: {\"candidates\":[{\"content\":{\"role\":\"model\",\"parts\":[{\"functionCall\":{\"id\":\"c1\",\"name\":\"sum\",\"args\":{\"from\":\"2026-11-01\"}},\"thoughtSignature\":\"sig==\"}]}}]}\n\n")
	}))
	defer srv.Close()

	var parts []Part
	err := New("k", "m").WithBaseURL(srv.URL).Stream(context.Background(), Request{}, func(r *Response) error {
		parts = append(parts, r.Candidates[0].Content.Parts...)
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
	if len(parts) != 2 || parts[0].Text != "You spent " {
		t.Fatalf("parts: %+v", parts)
	}
	fc := parts[1].FunctionCall
	if fc == nil || fc.Name != "sum" || fc.ID != "c1" || fc.Args["from"] != "2026-11-01" {
		t.Fatalf("function call: %+v", fc)
	}
	if parts[1].ThoughtSignature != "sig==" {
		t.Fatal("thought signature lost")
	}

	// the signature has to survive a round trip back into the next request
	b, _ := json.Marshal(parts[1])
	if !strings.Contains(string(b), `"thoughtSignature":"sig=="`) {
		t.Fatalf("signature not re-encoded: %s", b)
	}
}
