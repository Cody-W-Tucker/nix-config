# Langfuse

- Keep Langfuse integrations and helpers in this folder even when another aspect consumes them (the harness client joins `harness.includes` from `client.nix`).
- When changing an endpoint, evaluate the setting on the producer and on each consumer and confirm they agree. Claim connectivity only after checking from the consumer.
- Langfuse's Postgres, ClickHouse and Redis stay on the releases in Langfuse's own `docker-compose.yml` for the version we run. Renovate does not propose newer ones, so compare them when reviewing a Langfuse update. Such a move needs a fresh backup and gets its own pull request.
