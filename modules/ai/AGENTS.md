# AI Services and Clients

- Put coding agents, plugins and MCP wiring in [harness/](harness/AGENTS.md). `harness/opencode.nix` owns OpenCode and Browse on both hosts.
- Keep NAS service clients beside the service. Hindsight and Langfuse use `client.nix`; Beast's `llama-dictate` lives in `llama-swap/dictation.nix` beside the endpoint and speech history.
- When changing an endpoint, evaluate the setting on the producer and on each consumer and confirm they agree. Claim connectivity only after checking from the consumer.
- Langfuse's Postgres, ClickHouse and Redis stay on the releases in Langfuse's own `docker-compose.yml` for the version we run. Renovate does not propose newer ones, so compare them when reviewing a Langfuse update. Such a move needs a fresh backup and gets its own pull request.
