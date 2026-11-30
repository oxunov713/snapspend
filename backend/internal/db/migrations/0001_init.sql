CREATE TABLE users (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    email         text NOT NULL,
    password_hash text NOT NULL,
    name          text NOT NULL DEFAULT '',
    created_at    timestamptz NOT NULL DEFAULT now()
);

-- lower(email) so "Aziz@Mail.com" and "aziz@mail.com" count as the same account
CREATE UNIQUE INDEX users_email_key ON users (lower(email));

CREATE TABLE categories (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    uuid NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    name       text NOT NULL,
    color      text NOT NULL DEFAULT '#7C8CA8',
    icon       text NOT NULL DEFAULT 'tag',
    is_default boolean NOT NULL DEFAULT false,
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX categories_user_name_key ON categories (user_id, lower(name));

CREATE TABLE expenses (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id        uuid NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    -- id generated on the phone, so a retried offline sync doesn't create duplicates
    client_id      uuid,
    category_id    uuid REFERENCES categories (id) ON DELETE SET NULL,
    -- money is stored as an integer in minor units (tiyin / cents), never as float
    amount_minor   bigint NOT NULL CHECK (amount_minor > 0),
    currency       text NOT NULL CHECK (currency IN ('UZS', 'USD')),
    merchant       text NOT NULL DEFAULT '',
    note           text NOT NULL DEFAULT '',
    payment_method text NOT NULL DEFAULT 'card' CHECK (payment_method IN ('cash', 'card')),
    source         text NOT NULL DEFAULT 'manual' CHECK (source IN ('manual', 'receipt', 'ai_text')),
    spent_at       timestamptz NOT NULL,
    created_at     timestamptz NOT NULL DEFAULT now(),
    updated_at     timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX expenses_user_spent_idx ON expenses (user_id, spent_at DESC);
CREATE UNIQUE INDEX expenses_user_client_key ON expenses (user_id, client_id) WHERE client_id IS NOT NULL;
