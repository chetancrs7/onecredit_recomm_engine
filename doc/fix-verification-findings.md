# fix/verification-findings

Fixes for four problems found by an end-to-end check of `main`. The check rebuilt the stack from scratch
(`just down`, `just up`, `just publish`, `just consumer`, `just api`) and then:

- compared the database with an independent, time-ordered replay of `data/feed.jsonl`;
- re-embedded all 2,000 companies and compared each with its stored vector;
- republished the feed while the consumer ran;
- stopped Postgres with messages waiting;
- called the API for every active company;
- ran the tests, lint and the eval.

All of that passed except the four points below.

## 1. The eval's bge-small numbers changed between builds

`bge_small_retriever` took ties in HNSW's order, which depends on how the index was built. Two builds of the
same feed gave bge-small 0.9498 and 0.9447 NDCG@4. 59 shared descriptions belong to both categorised and
uncategorised companies, so which twin wins a tie changes the score. The bag of words always broke ties by
lower id, so the two retrievers weren't compared on the same rule.

**Change:** `bge_small_retriever` doubles its `find_similar` limit until it has every company tied with the
k-th kept score, then sorts by `(-score, id)`. Two runs now write byte-identical `eval/results.md` files.

**Consequence:** with the same tie rule, bge-small scores 0.9293 NDCG@4 on the first table against the bag
of words' 0.9397. Averaged over 10 random tie orders it is 0.947 against 0.951, so the result doesn't come
from the lower-id rule. The earlier pass came from the uneven comparison.

- I offered three options: tie-aware expected scores with the guard moved to the twins-removed table, lower-id
  ties with the guard moved, or keeping the guard as specified.
- The choice was to **keep the guard as specified**. So `just eval` exits 1 on this feed, and the results
  file is still written.
- bge-small still wins clearly once exact-text twins are removed: 0.5167 against 0.3385.
- DESIGN.md, README.md and SETUP.md say so.
- The English/Malay split was re-measured with a new keyword heuristic: 564 Malay queries, against 546 before.
  bge-small's P@4 is 0.59 on English and 0.32 on Malay, the bag of words 0.30 on Malay, and 95% of a Malay
  query's neighbours are Malay.

Test: `test_bge_small_breaks_score_ties_by_id` inserts tied companies in reverse id order. It fails on the
old code, which returned SYN-000006 first.

## 2. A 503 during a database outage took 10 s

The handler borrowed a connection with the pool's default 10 s timeout, so the portal waited 10 s for its
503.

**Change:**
- `db.conn()` takes an optional `timeout`.
- The similar-companies handler passes `DB_WAIT_TIMEOUT_S = 1.0`. The `PoolTimeout` it raises is an
  `OperationalError`, so it becomes the existing 503.
- Measured live with Postgres stopped: three requests got their 503 in 1.01 to 1.02 s, against 10.0 s before.

`db.close_pool()` also takes a `timeout`, so tests can close a pool whose worker is still connecting to an
unreachable host. Without it, closing that pool took 9 s on Windows.

Test: `test_unreachable_database_is_a_503_within_the_wait_timeout` points the pool at a closed port.

## 3. Every replay of the feed added 37 messages to the dead-letter queue again

Poison messages never reached `processed_messages`, so they were dead-lettered on every delivery. The DLQ
held 74 messages after two publishes and 111 after three.

**Change:**
- Migration `004_dead_letters.sql` adds `dead_letters (message_id PRIMARY KEY, error, dead_lettered_at)`.
- For a parse failure, the consumer records the id and error, and publishes to the DLQ, in one transaction.
  The id is the AMQP `message_id`, else the SHA-256 of the body.
- The transaction commits after the publish is confirmed, and the message is acked after the commit.
- A repeat with the same error is acked as `duplicate`.
- A new error for the same id is dead-lettered again, for example after a parser change.
- A database outage requeues the message, as on the main path.
- The worst case, a crash between the publish and the commit, is a second copy, never a lost one.

Only parse failures are deduplicated. An unexpected error while applying an event may be transient, and a
replay should retry it rather than skip it.

Measured live: the feed published twice leaves 32 messages in the DLQ. The feed has 37 bad lines, 5 of them
repeats.

Tests:
- `test_replayed_poison_message_is_dead_lettered_once`
- `test_poison_message_with_a_new_error_is_dead_lettered_again`
- `test_poison_message_during_a_database_outage_is_requeued`
- `test_malformed_published_twice_is_dead_lettered_once`, through RabbitMQ
- The real-feed tests now expect 32 dead letters, and a second replay of only duplicates.

## 4. `just lint` was a stub

**Change:** `just lint` runs `ruff check .`, `ruff format --check src tests` and `pyright`. `producer/` is left
out of the format check, because it was provided with the brief and keeps its own formatting. The
`just setup` comment no longer says it only installs the producer's dependencies.

## Not changed

The API's `ORDER BY embedding <=> q` has no id tie-break, because adding one would stop HNSW from serving the
order. Equal-score twins came back in the same order on repeated calls, and any of them is an equally valid
card.

## Checks

- `just lint`: clean.
- `just test`: 150 passed.
- Live, on a fresh build:
  - the replay comparison: 0 differences;
  - the API sweep: 1,992 companies, 0 invariant failures, top-4 scores equal to an exact search;
  - the 503s: within 1.02 s;
  - the DLQ: 32 messages.
