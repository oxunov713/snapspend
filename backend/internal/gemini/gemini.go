// Package gemini is a small client for the Gemini REST API (generateContent).
// We call the HTTP API directly instead of using the SDK: it keeps the moving parts
// visible and the request/response shapes are only a few structs.
package gemini

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"strings"
	"time"
)

const defaultBaseURL = "https://generativelanguage.googleapis.com/v1beta"

var ErrRateLimited = errors.New("gemini: rate limited")

// APIError is any non-2xx answer from Gemini.
type APIError struct {
	Status  int
	Message string
}

func (e *APIError) Error() string {
	return fmt.Sprintf("gemini: %d %s", e.Status, e.Message)
}

type Client struct {
	apiKey  string
	model   string
	baseURL string
	http    *http.Client
}

func New(apiKey, model string) *Client {
	return &Client{
		apiKey:  apiKey,
		model:   model,
		baseURL: defaultBaseURL,
		// no client-wide timeout: each call gets a deadline through its context,
		// and a timeout here would also cut long streams
		http: &http.Client{},
	}
}

// WithBaseURL points the client somewhere else — tests use it with a fake server.
func (c *Client) WithBaseURL(u string) *Client {
	c.baseURL = strings.TrimRight(u, "/")
	return c
}

// ---- request / response shapes ----

type Content struct {
	Role  string `json:"role,omitempty"`
	Parts []Part `json:"parts"`
}

// Part is one piece of a message. Only one of the payload fields is set.
// ThoughtSignature must be sent back untouched with the part it came on —
// Gemini 3 rejects a function-calling turn without it.
type Part struct {
	Text             string            `json:"text,omitempty"`
	Thought          bool              `json:"thought,omitempty"`
	ThoughtSignature string            `json:"thoughtSignature,omitempty"`
	InlineData       *Blob             `json:"inlineData,omitempty"`
	FunctionCall     *FunctionCall     `json:"functionCall,omitempty"`
	FunctionResponse *FunctionResponse `json:"functionResponse,omitempty"`
}

type Blob struct {
	MimeType string `json:"mimeType"`
	Data     string `json:"data"` // base64
}

type FunctionCall struct {
	ID   string         `json:"id,omitempty"`
	Name string         `json:"name"`
	Args map[string]any `json:"args,omitempty"`
}

type FunctionResponse struct {
	ID       string         `json:"id,omitempty"`
	Name     string         `json:"name"`
	Response map[string]any `json:"response"`
}

type Tool struct {
	FunctionDeclarations []FunctionDeclaration `json:"functionDeclarations"`
}

type FunctionDeclaration struct {
	Name        string         `json:"name"`
	Description string         `json:"description"`
	Parameters  map[string]any `json:"parameters,omitempty"`
}

type GenerationConfig struct {
	Temperature        *float64       `json:"temperature,omitempty"`
	MaxOutputTokens    int            `json:"maxOutputTokens,omitempty"`
	ResponseMimeType   string         `json:"responseMimeType,omitempty"`
	ResponseJSONSchema map[string]any `json:"responseJsonSchema,omitempty"`
}

type Request struct {
	SystemInstruction *Content          `json:"systemInstruction,omitempty"`
	Contents          []Content         `json:"contents"`
	Tools             []Tool            `json:"tools,omitempty"`
	GenerationConfig  *GenerationConfig `json:"generationConfig,omitempty"`
}

type Candidate struct {
	Content      Content `json:"content"`
	FinishReason string  `json:"finishReason"`
}

type Response struct {
	Candidates     []Candidate `json:"candidates"`
	PromptFeedback *struct {
		BlockReason string `json:"blockReason"`
	} `json:"promptFeedback,omitempty"`
	UsageMetadata struct {
		PromptTokenCount     int `json:"promptTokenCount"`
		CandidatesTokenCount int `json:"candidatesTokenCount"`
		TotalTokenCount      int `json:"totalTokenCount"`
	} `json:"usageMetadata"`
}

// Text joins the visible text of the first candidate (thought summaries are skipped).
func (r *Response) Text() string {
	if len(r.Candidates) == 0 {
		return ""
	}
	var b strings.Builder
	for _, p := range r.Candidates[0].Content.Parts {
		if !p.Thought {
			b.WriteString(p.Text)
		}
	}
	return b.String()
}

// Helpers for building messages.

func UserText(text string) Content {
	return Content{Role: "user", Parts: []Part{{Text: text}}}
}

func SystemText(text string) *Content {
	return &Content{Parts: []Part{{Text: text}}}
}

func Float(v float64) *float64 { return &v }

// ---- calls ----

// Generate sends one request and waits for the full answer.
// A 429 or 503 is retried once after a short pause — Gemini returns those under load.
func (c *Client) Generate(ctx context.Context, req Request) (*Response, error) {
	var lastErr error
	for attempt := 0; attempt < 2; attempt++ {
		if attempt > 0 {
			select {
			case <-time.After(1500 * time.Millisecond):
			case <-ctx.Done():
				return nil, ctx.Err()
			}
		}
		resp, err := c.post(ctx, ":generateContent", req)
		if err != nil {
			lastErr = err
			if retryable(err) {
				continue
			}
			return nil, err
		}
		defer resp.Body.Close()

		var out Response
		if err := json.NewDecoder(resp.Body).Decode(&out); err != nil {
			return nil, fmt.Errorf("gemini: decode response: %w", err)
		}
		if err := checkBlocked(&out); err != nil {
			return nil, err
		}
		return &out, nil
	}
	return nil, lastErr
}

// GenerateJSON asks for JSON that matches schema and decodes it into dst.
// The schema guarantees valid JSON, not correct values — callers still validate.
func (c *Client) GenerateJSON(ctx context.Context, req Request, schema map[string]any, dst any) error {
	if req.GenerationConfig == nil {
		req.GenerationConfig = &GenerationConfig{}
	}
	req.GenerationConfig.ResponseMimeType = "application/json"
	req.GenerationConfig.ResponseJSONSchema = schema

	resp, err := c.Generate(ctx, req)
	if err != nil {
		return err
	}
	text := resp.Text()
	if text == "" {
		return errors.New("gemini: empty response")
	}
	if err := json.Unmarshal([]byte(text), dst); err != nil {
		return fmt.Errorf("gemini: response is not the expected JSON: %w", err)
	}
	return nil
}

// Stream calls streamGenerateContent with Server-Sent Events and hands every chunk
// to onChunk as soon as it arrives. Returning an error from onChunk stops the stream.
func (c *Client) Stream(ctx context.Context, req Request, onChunk func(*Response) error) error {
	resp, err := c.post(ctx, ":streamGenerateContent?alt=sse", req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()

	scanner := bufio.NewScanner(resp.Body)
	scanner.Buffer(make([]byte, 0, 64*1024), 4*1024*1024)
	for scanner.Scan() {
		line := scanner.Text()
		data, ok := strings.CutPrefix(line, "data:")
		if !ok {
			continue // blank separator lines and comments
		}
		var chunk Response
		if err := json.Unmarshal([]byte(strings.TrimSpace(data)), &chunk); err != nil {
			return fmt.Errorf("gemini: bad stream chunk: %w", err)
		}
		if err := checkBlocked(&chunk); err != nil {
			return err
		}
		if err := onChunk(&chunk); err != nil {
			return err
		}
	}
	return scanner.Err()
}

func (c *Client) post(ctx context.Context, method string, body Request) (*http.Response, error) {
	payload, err := json.Marshal(body)
	if err != nil {
		return nil, err
	}
	url := fmt.Sprintf("%s/models/%s%s", c.baseURL, c.model, method)
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, url, bytes.NewReader(payload))
	if err != nil {
		return nil, err
	}
	req.Header.Set("Content-Type", "application/json")
	// key in a header, not in the URL, so it never ends up in proxy or access logs
	req.Header.Set("x-goog-api-key", c.apiKey)

	resp, err := c.http.Do(req)
	if err != nil {
		return nil, fmt.Errorf("gemini: %w", err)
	}
	if resp.StatusCode/100 == 2 {
		return resp, nil
	}

	defer resp.Body.Close()
	raw, _ := io.ReadAll(io.LimitReader(resp.Body, 4096))
	var e struct {
		Error struct {
			Message string `json:"message"`
		} `json:"error"`
	}
	msg := string(raw)
	if json.Unmarshal(raw, &e) == nil && e.Error.Message != "" {
		msg = e.Error.Message
	}
	if resp.StatusCode == http.StatusTooManyRequests {
		return nil, fmt.Errorf("%w: %s", ErrRateLimited, msg)
	}
	return nil, &APIError{Status: resp.StatusCode, Message: msg}
}

func retryable(err error) bool {
	var apiErr *APIError
	return errors.Is(err, ErrRateLimited) || (errors.As(err, &apiErr) && apiErr.Status == http.StatusServiceUnavailable)
}

func checkBlocked(r *Response) error {
	if r.PromptFeedback != nil && r.PromptFeedback.BlockReason != "" {
		return fmt.Errorf("gemini: prompt blocked: %s", r.PromptFeedback.BlockReason)
	}
	return nil
}
