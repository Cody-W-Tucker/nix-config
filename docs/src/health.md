# Health

Monitoring runs on the NAS: it scrapes and stores both machines' metrics, logs and outbound records in one place. Kintsugi on the NAS turns most firing alerts into Pi repair sessions; only repairs needing you become board tasks, and every run leaves its summary in the board's `repairs` channel.

```mermaid
flowchart LR
    beast["beast"]
    nas["NAS"]
    exp["Exporters on both hosts<br/>node · SMART · GPU · user services<br/>NAS adds nginx · ZFS · restic"]
    logs["fluent-bit on both hosts<br/>journals · egress"]
    audit["Outbound audit on both<br/>OpenSnitch · DNS on NAS"]
    stores["Prometheus · Loki on NAS<br/>metrics · logs · egress"]
    grafana["Grafana"]
    rules["Alert rules<br/>system · user · hardware · backups · local models"]
    kintsugi["Kintsugi on NAS<br/>checks firing alerts"]
    repair["Pi repair sessions<br/>on the NAS"]
    board["Message board tasks"]
    repairs["Repairs channel on the board"]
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
    rules -->|"fires alerts into"| kintsugi
    kintsugi -->|"sends each problem to"| repair
    repair -->|"asks on a board task when<br/>it needs you or cannot run"| board
    repair -->|"posts its summary<br/>after every run, unpinged"| repairs
    board -->|"your answer or dismissal<br/>of a question returns to"| repair
    board -->|"when the board is down, the<br/>question goes to Discord instead"| inbox
    rt -->|"notifies open apps on"| beast
    rt -->|"stops bad switches on"| beast
    rt -->|"stops bad switches on"| nas
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Metrics | Prometheus on the NAS collects both hosts' node, disk and GPU metrics, each host's failed user services, and the NAS's nginx, ZFS and restic metrics, keeping a year. | [monitoring.nix](../../modules/system/monitoring/monitoring.nix), [logging.nix](../../modules/system/monitoring/logging.nix) |
| Logs and egress | fluent-bit ships both journals, nginx access logs and outbound connection records to Loki; DNS lookups are recorded on the NAS. | [logging.nix](../../modules/system/monitoring/logging.nix), [egress-audit.nix](../../modules/system/monitoring/egress-audit.nix) |
| Dashboards | Grafana reads Prometheus and Loki with three dashboards from Nix, and custom dashboards stay in Grafana. Langfuse and Uptime Kuma keep separate dashboards, though Langfuse's export jobs appear in backup alerts. | [monitoring.nix](../../modules/system/monitoring/monitoring.nix), [_dashboards/](../../modules/system/monitoring/_dashboards/) |
| Alert rules | Each need declares its alerts beside the service it watches, and Kintsugi generates the Prometheus rules from them. Backups, [memory saving](agents.md#memory-hindsight) and [local models](local-models.md#model-service) also declare objectives beside their alerts. | [healthy-hosts.nix](../../modules/system/monitoring/healthy-hosts.nix), [monitoring.nix](../../modules/system/monitoring/monitoring.nix), [backups.nix](../../modules/system/backups/backups.nix) |
| Escalation | Kintsugi checks alerts every five minutes on the NAS and sends each problem to a Pi session naming the experience at risk, target reading and runbook. A failed-service alert names the unit. Every run posts to `repairs`; you get a board task only when a session needs you. The two [Nginx alerts](network.md#app-opening-checks), three [Syncthing alerts](backups.md#syncthing), the local-model eviction alert and the two [input-update freshness alerts](updates.md#nightly-input-updates) notify you only and start no agent. | [escalate.nix](../../modules/system/monitoring/escalate.nix) |
| Runtime truth | Checks boot ordering before a switch, records the last failed nightly build for `runtime-truth failed`, and tells beast's open apps to restart after an update. | [runtime-truth.nix](../../modules/system/monitoring/runtime-truth.nix) |

## Coverage

Both machines report the same basic health; the NAS adds service and storage watch.

- **What goes in:** node, SMART and GPU metrics from both hosts; failed user-service states from both hosts; journals and outbound connections from both; DNS and nginx logs from the NAS.
- **What comes out:** a year of metrics, fourteen days of journals, and thirty days of outbound and DNS records.
- **Who uses it:** you in Grafana, and the alert rules reading the same metrics.
- **What it relies on:** Tailscale for beast's data to reach the NAS. A silent beast raises nothing because beast suspends after an hour idle; nothing outside the NAS notices when the NAS is down. Evaluation fails when Prometheus collects no targets from another host, so a broken collection stops the build instead of quietly dropping beast.

## Outbound and DNS audit

Every new outbound connection is recorded in passing, so you can see which program reached where.

- **What goes in:** new connections from either host and DNS queries on the NAS; internal networks, tailnet names and local domain names are dropped.
- **What comes out:** the Network Activity dashboard by program, destination, country and blocked lookups. Its background filter hides Tailscale and Syncthing by default.
- **What it relies on:** allow-only logging. It never prompts or blocks, and VPN-confined downloads show only their tunnel endpoint.

## Who hears about it

You are pinged about a repair only when its Pi session needs a decision, cannot run, or a problem outlasts its reminders; every run still leaves a summary in `repairs`.

- **What goes in:** alert and objective rules for failed system and user services, degraded systems, heat, load, memory, disk, pool and drive health, backups, memory saves failing, a local model failing to answer and a silent NAS. Flake inputs not finishing on schedule also fire. An open question holds back reminders about that same problem, and a host's next problem is handed out once no agent works on that host.
- **What comes out:** Pi's own summary of every run, posted without a ping to the board's `repairs` channel; it is a history, not proof of a fix. A board task, pinged on Discord, when Pi asks, cannot run, or a problem is still broken a day later; a cannot-run task's answer starts no agent. A problem that keeps coming back reaches you after three tries.
- **Who uses it:** you, answering on the board and reading the repairs history; your answer or dismissal of a Pi question returns to that session, except on a cannot-run task, where answers start nothing.
- **What it relies on:** the board, or Discord if it fails; a recovered problem clears only once it stays recovered, which needs each host's load series still arriving. Quiet nightly tasks never ping or block. A stopped NAS warns no one.

## Runtime truth

Three checks keep a bad switch or a stale process from passing silently.

- **What goes in:** unit ordering for every switch, the last unsuccessful nightly build, and running desktop apps on beast.
- **What comes out:** a switch stops on an ordering cycle; `runtime-truth failed` shows failed units and the last failed job after a reboot; beast gets one restart notice per update.
- **Who uses it:** you when switching or checking failures, and beast's desktop session.
- **What it relies on:** generated systemd units and older user profile generations; it notifies only desktop apps in the current profile.
