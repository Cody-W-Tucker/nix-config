# Monitoring, logs and traces

Grafana, Uptime Kuma and Langfuse on the NAS give you live visibility into host health, logs, outbound network traffic and coding-agent traces in one place.

## Dashboards

| Tool | URL | Shows |
| --- | --- | --- |
| Grafana | [monitoring.homehub.tv](https://monitoring.homehub.tv) | Host metrics, 5-day centralized journals and 30-day outbound egress records (no push alerts; check the dashboards or ask an agent to build one). |
| Uptime Kuma | [uptime.homehub.tv](https://uptime.homehub.tv) | Service availability monitors managed in its web UI. |
| Langfuse | [langfuse.homehub.tv](https://langfuse.homehub.tv) | Coding-agent and Hermes traces, prompt and skill versions, tool latency and nightly alignment scores. |

Backup panels stay empty whenever the NAS backup disk is unmounted.

## Unresolved failures

Run `runtime-truth failed` on either host to see what still needs attention: any currently failed systemd unit plus the last unsuccessful nightly build, preserved across reboots.

## Outbound connection audit

Both hosts record every new non-local outbound connection and every NAS DNS query for 30 days, tagged with program, command line and country. Recording is passive and never prompts or blocks; local LAN and Tailscale traffic is excluded, and VPN-confined media apps show only their tunnel endpoint.

## How it's built

- [Grafana, Prometheus and Loki](../../modules/observability/monitoring.nix)
- [Uptime Kuma](../../modules/observability/uptime-kuma.nix)
- [Langfuse trace server](../../modules/ai/langfuse/langfuse.nix)
- [Outbound egress audit](../../modules/observability/egress-audit.nix)
- [Unresolved failure tracking](../../modules/observability/runtime-truth.nix)
- [Journal log shipping](../../modules/observability/logging.nix)
