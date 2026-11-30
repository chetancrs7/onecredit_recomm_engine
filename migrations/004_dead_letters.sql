CREATE TABLE IF NOT EXISTS dead_letters (
    message_id text PRIMARY KEY,
    error text NOT NULL,
    dead_lettered_at timestamptz NOT NULL DEFAULT now()
);
