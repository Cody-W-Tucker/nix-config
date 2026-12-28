# Health

Monitoring runs on the NAS: it scrapes and stores both machines' metrics, logs and outbound records in one place. A timer on the NAS turns firing rules into an agent session and one Discord Inbox message.

```mermaid
flowchart LR
    beast["beast"]
    nas["NAS"]
    exp["Exporters on both hosts<br/>node · SMART · GPU<br/>NAS adds nginx · ZFS · restic"]
    logs["fluent-bit on both hosts<br/>journals · egress"]
    audit["Outbound audit on both<br/>OpenSnitch · DNS on NAS"]
    stores["Prometheus · Loki · Tempo on NAS<br/>metrics · logs · egress"]
    grafana["Grafana"]
    rules["Alert rules<br/>system · hardware · backups"]
    escalate["NAS escalation timer"]
    agent["OpenCode session"]
    inbox["Discord Inbox"]
    rt["runtime-truth on both hosts<br/>switch gate · failed marker · beast app notice"]

    beast -->|"reports metrics through"| exp
    nas -->|"reports metrics through"| exp
    exp -->|"scraped by Prometheus"| stores
    beast -->|"ships journals and egress over Tailscale"| logs
    nas -->|"ships journals and egress locally"| logs
    beast -->|"records connections in"| audit
    nas -->|"records connections and lookups in"| audit
    audit -->|"parsed into egress records"| logs
    logs -->|"forwarded to Loki"| stores
    stores -->|"queried by Grafana"| grafana
    stores -->|"evaluated by Prometheus"| rules
    rules -->|"fires alerts into"| escalate
    escalate -->|"starts or continues"| agent
    agent -->|"session link posted to"| inbox
    escalate -->|"one message posted to"| inbox
    rt -->|"notifies open apps on"| beast
    rt -->|"stops bad switches on"| beast
    rt -->|"stops bad switches on"| nas
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Metrics | Prometheus on the NAS collects both hosts' node, disk and GPU metrics and the NAS's nginx, ZFS and restic metrics, keeping a year. | [monitoring.nix](../../modules/system/monitoring/monitoring.nix), [logging.nix](../../modules/system/monitoring/logging.nix) |
| Logs and egress | fluent-bit ships both journals, nginx access logs and outbound connection records to Loki; DNS lookups are recorded on the NAS. | [logging.nix](../../modules/system/monitoring/logging.nix), [egress-audit.nix](../../modules/system/monitoring/egress-audit.nix) |
| Dashboards and traces | Grafana reads Prometheus, Loki and Tempo with three dashboards from Nix; Tempo has no producer, and custom dashboards stay in Grafana. Langfuse and Uptime Kuma keep separate dashboards, though Langfuse's export jobs appear in backup alerts. | [monitoring.nix](../../modules/system/monitoring/monitoring.nix), [_dashboards/](../../modules/system/monitoring/_dashboards/) |
| Alert rules | Hardware and system rules live next to escalation; backup alerts watch failed runs, skipped exports, stale snapshots and missing backup metrics. | [host-problems.nix](../../modules/system/monitoring/host-problems.nix), [backups.nix](../../modules/system/backups/backups.nix) |
| Escalation | A NAS timer reads firing alerts every five minutes, starts or continues one agent session per host, and posts one Discord Inbox message per problem per day. | [escalate.nix](../../modules/system/monitoring/escalate.nix) |
| Runtime truth | Checks boot ordering before a switch, records the last failed nightly build for `runtime-truth failed`, and tells beast's open apps to restart after an update. | [runtime-truth.nix](../../modules/system/monitoring/runtime-truth.nix) |

## Coverage

Both machines report the same basic health; the NAS adds service and storage watch.

- **What goes in:** node, SMART and GPU metrics from both hosts; journals and outbound connections from both; DNS and nginx logs from the NAS.
- **What comes out:** a year of metrics, five days of journals, and thirty days of outbound and DNS records.
- **Who uses it:** you in Grafana, and the alert rules reading the same metrics.
- **What it relies on:** Tailscale for beast's data to reach the NAS. A silent beast raises nothing because beast suspends after an hour idle; nothing outside the NAS notices when the NAS is down.

## Outbound and DNS audit

Every new outbound connection is recorded in passing, so you can see which program reached where.

- **What goes in:** new connections from either host and DNS queries on the NAS; internal networks, tailnet names and local domain names are dropped.
- **What comes out:** the Network Activity dashboard by program, destination, country and blocked lookups. Its background filter hides Tailscale and Syncthing by default.
- **What it relies on:** allow-only logging. It never prompts or blocks, and VPN-confined downloads show only their tunnel endpoint.

## Who hears about it

An alert reaches you only through Discord Inbox, after the agent has had its chance.

- **What goes in:** firing rules for failed services, degraded systems, heat, load, memory, disk, pool and drive health, backups and a silent NAS.
- **What comes out:** an agent session per host and an Inbox message with its link. Recurring problems go to you after three tries; recovered problems clear.
- **Who uses it:** you and the agent working in `/etc/nixos`; no email or push exists.
- **What it relies on:** OpenCode Web, Prometheus and the NAS timer. If the whole NAS stops, nothing sends the warning.

## Runtime truth

Three checks keep a bad switch or a stale process from passing silently.

- **What goes in:** unit ordering for every switch, the last unsuccessful nightly build, and running desktop apps on beast.
- **What comes out:** a switch stops on an ordering cycle; `runtime-truth failed` shows failed units and the last failed job after a reboot; beast gets one restart notice per update.
- **Who uses it:** you when switching or checking failures, and beast's desktop session.
- **What it relies on:** generated systemd units and older user profile generations; it notifies only desktop apps in the current profile.
