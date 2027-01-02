# Langfuse

Self-hosted LLM observability stack on `nas`, trace exporters for coding harnesses and Hermes, database backups, and Prometheus/Grafana monitoring. See [AGENTS.md](AGENTS.md) for deployment invariants, [Harnesses](../../../docs/src/coding-agents.md#tracing), and [Health](../../../docs/src/monitoring.md).

## External repositories

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [langfuse/langfuse](https://github.com/langfuse/langfuse) | Langfuse web/worker containers and Python SDK | [langfuse.nix](langfuse.nix), [_sdk.nix](_sdk.nix) |
| [langfuse/claude-observability-plugin](https://github.com/langfuse/claude-observability-plugin) | Claude Code trace export plugin | [client.nix](client.nix), [_claude-plugin.nix](_claude-plugin.nix) |
| [Cody-W-Tucker/Cognitive-Assistant](https://github.com/Cody-W-Tucker/Cognitive-Assistant) | OTEL harness wiring, `memory-observe`, `mode-radar`, Laya classifiers, Hermes trace patch | [langfuse.nix](langfuse.nix), [client.nix](client.nix) |

## Files here

| File | Purpose |
| --- | --- |
| [langfuse.nix](langfuse.nix) | Langfuse Docker stack (web, worker, ClickHouse, Postgres, Redis, MinIO), scoring timers, OTEL collector |
| [client.nix](client.nix) | Client-side OTEL and Claude Code plugin export (`langfuse.client`) |
| [backups.nix](backups.nix) | Nightly Postgres and ClickHouse backup units ([langfuse-postgres.sh](langfuse-postgres.sh), [langfuse-clickhouse.sh](langfuse-clickhouse.sh)) |
| [_sdk.nix](_sdk.nix), [_claude-plugin.nix](_claude-plugin.nix) | Pinned Python Langfuse SDK wheel and Claude observability plugin wrapper |
| [_monitoring.nix](_monitoring.nix), [_alerts.nix](_alerts.nix), [_dashboard.nix](_dashboard.nix) | Collector/API metrics ([langfuse-metrics.py](langfuse-metrics.py)), Prometheus alerts, Grafana dashboard |
| [langfuse-env.example](langfuse-env.example) | Example environment variables for Langfuse |
