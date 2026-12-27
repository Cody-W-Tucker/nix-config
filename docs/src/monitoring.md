# Monitoring, logs and traces

Grafana, Uptime Kuma and Langfuse on the NAS give you live visibility into host health, customer sites, logs, outbound network traffic and coding-agent traces in one place.

## Dashboards

| Tool | URL | Shows |
| --- | --- | --- |
| Grafana | [monitoring.homehub.tv](https://monitoring.homehub.tv) | A year of host metrics, 5-day centralized journals and 30-day outbound egress records. |
| Uptime Kuma | [uptime.homehub.tv](https://uptime.homehub.tv) | Tracks whether your customers' websites are up or down, with monitors managed in its web UI. |
| Langfuse | [langfuse.homehub.tv](https://langfuse.homehub.tv) | Coding-agent and Hermes traces, prompt and skill versions, tool latency and nightly alignment scores. |

Backup panels stay empty whenever the NAS backup disk is unmounted.

The Hardware Health & Alerts, NAS Backups and Network Activity dashboards come from this repository, so edits made in Grafana do not survive the next switch. Dashboards you create in Grafana itself remain there.

## System health and unresolved failures

When something breaks on either host, an agent starts fixing it and you get one Inbox message with a link to its session. A hard drive with unreadable sectors gets the same message, even while its overall health check still passes. If the same problem keeps coming back, the message says it needs you. Local AI model serving on the NAS gets an agent after five minutes failed, checking logs and GPU memory, instead of waiting for the general failed-service hour. [`escalate.nix`](../../modules/observability/escalate.nix) and `host-problems.nix` beside it, plus problems declared beside the features they watch, list what counts as a problem.

`runtime-truth` watches system state across three touchpoints so broken updates and silent failures do not slip past you:

| Guard | What you see |
| --- | --- |
| **Pre-switch boot check** | Before `update` activates a new generation, it verifies systemd boot ordering and stops the switch if an ordering cycle would drop services. |
| **Desktop update notices** | Every 10 minutes on beast, it checks for running desktop apps still on an older generation and pops up a "Restart to use the update" notification once per update. |
| **Unresolved failures** | Run `runtime-truth failed` on either host to see currently failed systemd units plus the last unsuccessful nightly build (preserved across reboots). Ordinary nightly host-build failures only record that marker; they do not post to Discord. Flake-update failures needing attention post to Discord [Inbox](harness.md#memory-browse-and-inbox) with an OpenCode session link on the NAS. Upgrade failures also post the same way; see [Building and updating](getting-started.md). |

## Outbound connection audit

Both hosts record every new non-local outbound connection and every NAS DNS query for 30 days, tagged with program, command line and country. Recording is passive and never prompts or blocks; local LAN and Tailscale traffic is excluded, and VPN-confined media apps show only their tunnel endpoint.

Open **Network Activity** in Grafana to see that recording. You get connections by program, who is talking to what, countries reached, and DNS lookups allowed and blocked, with the latest connections and lookups as they happen.

| Filter | What it narrows |
| --- | --- |
| **Host** | Connections to the NAS, beast, or both. DNS is only recorded on the NAS. |
| **Background traffic** | Hides Tailscale and Syncthing by default, as their relay checks dominate recent connections. |
| **Search** | A program, domain, address or country, matched case-insensitively. |

Selecting a program or destination in a table narrows the whole dashboard to it. Devices that ask the router for DNS all appear as the router, and other devices show as addresses rather than names.

New programs compares against the 7 days before the selected period. It stays reliable only for periods up to 3 weeks, because records are kept for 30 days.

## How it's built

- [Grafana, Prometheus and Loki](../../modules/observability/monitoring.nix)
- [Uptime Kuma](../../modules/observability/uptime-kuma.nix)
- [Langfuse trace server](../../modules/ai/langfuse/langfuse.nix)
- [Outbound egress audit](../../modules/observability/egress-audit.nix)
- [System health and failure tracking](../../modules/observability/runtime-truth.nix)
- [Agent escalation for host problems](../../modules/observability/escalate.nix)
