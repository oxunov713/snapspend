-- One AI summary per user, month and language. fingerprint changes whenever
-- that month's expenses change, so we only call Gemini again when there's something new.
CREATE TABLE ai_insights (
    user_id     uuid NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    month       text NOT NULL,
    lang        text NOT NULL,
    fingerprint text NOT NULL,
    body        jsonb NOT NULL,
    created_at  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, month, lang)
);
