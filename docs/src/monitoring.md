# Monitoring, logs and traces

Grafana, Uptime Kuma and Langfuse on the NAS give you live visibility into host health, customer sites, logs, outbound network traffic and coding-agent traces in one place.

## Dashboards

| Tool | URL | Shows |
| --- | --- | --- |
| Grafana | [monitoring.homehub.tv](https://monitoring.homehub.tv) | Host metrics kept for a year, 5-day centralized journals and 30-day outbound egress records. Host problems reach you by Inbox push message instead; see below. |
| Uptime Kuma | [uptime.homehub.tv](https://uptime.homehub.tv) | Tracks whether your customers' websites are up or down, with monitors managed in its web UI. |
| Langfuse | [langfuse.homehub.tv](https://langfuse.homehub.tv) | Coding-agent and Hermes traces, prompt and skill versions, tool latency and nightly alignment scores. |

Backup panels stay empty whenever the NAS backup disk is unmounted.

## System health and unresolved failures

When something breaks, an agent starts on it and you get one Inbox message with a link to follow along. A failed NAS backup raises that message straight away, as do a backup that saved a snapshot but left an app database out, a backup that is overdue, or one that has stopped reporting. Another failed service or a degraded system waits an hour first. Low memory, a process killed for memory, a hot graphics card, processor or SSD, and long heavy processor load each raise their own message. So do stalled disks, heavy SSD writes, a nearly full main disk, an unhealthy ZFS pool, and a failing or worn-out drive. If the NAS stops reporting its health, you hear after 15 minutes; `beast` going quiet is ignored because it is often just off. If Prometheus itself does not answer for five minutes, you get the same kind of message, since nothing else could be detected until it returns. One session serves a host at a time, so a further problem there joins it instead of opening another. A problem still there a day later is announced again as “Still broken.” If the same problem returns after three tries in a day, the agent is not asked again and the message says it needs you. If no agent can be reached, the message says so and the link follows once one starts.

`runtime-truth` watches system state across three touchpoints so broken updates and silent failures do not slip past you:

| Guard | What you see |
| --- | --- |
| **Pre-switch boot check** | Before `update` activates a new generation, it verifies systemd boot ordering and stops the switch if an ordering cycle would drop services. |
| **Desktop update notices** | Every 10 minutes on beast, it checks for running desktop apps still on an older generation and pops up a "Restart to use the update" notification once per update. |
| **Unresolved failures** | Run `runtime-truth failed` on either host to see currently failed systemd units plus the last unsuccessful nightly build (preserved across reboots). Ordinary nightly host-build failures only record that marker; they do not post to Discord. Flake-update failures needing attention post to Discord [Inbox](harness.md#memory-browse-and-inbox) with an OpenCode session link on the NAS. Upgrade failures also post the same way; see [Building and updating](getting-started.md). |

## Outbound connection audit

Both hosts record every new non-local outbound connection and every NAS DNS query for 30 days, tagged with program, command line and country. Recording is passive and never prompts or blocks; local LAN and Tailscale traffic is excluded, and VPN-confined media apps show only their tunnel endpoint.

## How it's built

- [Grafana, Prometheus and Loki](../../modules/observability/monitoring.nix)
- [Uptime Kuma](../../modules/observability/uptime-kuma.nix)
- [Langfuse trace server](../../modules/ai/langfuse/langfuse.nix)
- [Outbound egress audit](../../modules/observability/egress-audit.nix)
- [System health and failure tracking](../../modules/observability/runtime-truth.nix)
- [Agent escalation for host problems](../../modules/observability/escalate.nix)
