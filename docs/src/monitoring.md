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
    wa["Workaround probes<br/>both hosts"]
    kintsugi["Kintsugi on NAS<br/>checks firing alerts"]
    repair["Kintsugi Pi sessions<br/>repair and diagnosis on the NAS"]
    board["Message board tasks"]
    repairs["Repairs channel on the board"]
    inbox["Discord Inbox"]
    rt["runtime-truth on both hosts<br/>switch gate · failed marker · beast app notice"]
    tracing["Langfuse tracing on NAS<br/>collector · API log · ClickHouse and containers"]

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
    wa -->|"once when the NAS starts a system<br/>with a different lockfile, an<br/>unneeded workaround alerts"| kintsugi
    kintsugi -->|"sends each problem to"| repair
    repair -->|"asks on a board task when<br/>it needs you or cannot run"| board
    repair -->|"posts its summary<br/>after every run, unpinged"| repairs
    repair -->|"are traced under<br/>the kintsugi environment"| tracing
    board -->|"your answer or dismissal<br/>of a question returns to"| repair
    board -->|"when the board is down, the<br/>question goes to Discord instead"| inbox
    tracing -->|"reports collector, API, ingestion and container metrics through"| exp
    tracing -->|"reports collector retries in"| logs
    rt -->|"notifies open apps on"| beast
    rt -->|"stops bad switches on"| beast
    rt -->|"stops bad switches on"| nas
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Metrics | Prometheus on the NAS collects both hosts' node, disk and GPU metrics, each host's failed user services, and the NAS's nginx, ZFS and restic metrics, keeping a year. | [monitoring-stack.nix](../../modules/system/monitoring/monitoring-stack.nix), [logging.nix](../../modules/system/monitoring/logging.nix) |
| Logs and egress | fluent-bit ships both journals, nginx access logs and outbound connection records to Loki; DNS lookups are recorded on the NAS. | [logging.nix](../../modules/system/monitoring/logging.nix), [egress-audit.nix](../../modules/system/monitoring/egress-audit.nix) |
| Dashboards | Grafana reads Prometheus and Loki with three dashboards from Nix, and custom dashboards stay in Grafana. A Langfuse tracing dashboard is provisioned beside Langfuse on the NAS; Uptime Kuma keeps its own. | [monitoring-stack.nix](../../modules/system/monitoring/monitoring-stack.nix), [_dashboards/](../../modules/system/monitoring/_dashboards/), [_dashboard.nix](../../modules/ai/langfuse/_dashboard.nix) |
| Alert rules | Each need declares its alerts beside the service it watches, and Kintsugi generates the Prometheus rules from them. Backups, [memory saving](personal-assistants.md#memory-hindsight) and [local models](local-models.md#model-service) also declare objectives beside their alerts. Langfuse declares five tracing alerts beside its server. | [healthy-hosts.nix](../../modules/system/monitoring/healthy-hosts.nix), [monitoring-stack.nix](../../modules/system/monitoring/monitoring-stack.nix), [_alerts.nix](../../modules/ai/langfuse/_alerts.nix) |
| Escalation | Kintsugi checks alerts every five minutes on the NAS and sends each problem to a Pi session with experience, target and runbook. A failed-service alert names the unit. Every run posts to `repairs`; you get a board task only for a decision or action only you can take. The [Nginx alerts](network.md#app-opening-checks), [Syncthing alerts](backups.md#syncthing), the local-model eviction alert and [input-update freshness alerts](system-updates.md#nightly-input-updates) notify you only. | [escalate.nix](../../modules/system/monitoring/escalate.nix) |
| Langfuse tracing | The NAS collector exposes metrics on loopback, a separate Nginx log records only API status and time, and a minutely sampler reads recent observations, ClickHouse counters and container cgroups. | [_monitoring.nix](../../modules/ai/langfuse/_monitoring.nix), [_dashboard.nix](../../modules/ai/langfuse/_dashboard.nix), [_alerts.nix](../../modules/ai/langfuse/_alerts.nix) |
| Runtime truth | Checks boot ordering before a switch, records the last failed nightly build for `runtime-truth failed`, and tells beast's open apps to restart after an update. | [runtime-truth.nix](../../modules/system/monitoring/runtime-truth.nix) |

## Coverage

Both machines report the same basic health; the NAS adds service and storage watch.

- **What goes in:** node, SMART and GPU metrics from both hosts; failed user-service states from both hosts; journals and outbound connections from both; DNS and nginx logs from the NAS.
- **What comes out:** a year of metrics, fourteen days of journals, and thirty days of outbound and DNS records.
- **Who uses it:** you in Grafana, and the alert rules reading the same metrics.
- **What it relies on:** Tailscale for beast's data to reach the NAS. A silent beast raises nothing because beast suspends after an hour idle; nothing outside the NAS notices when the NAS is down. Evaluation fails when Prometheus collects no targets from another host, so a broken collection stops the build instead of quietly dropping beast.

## Langfuse tracing

You can tell whether traces are arriving, late, failing or backing up, rather than discovering gaps in Langfuse itself.

- **What goes in:** collector metrics on NAS loopback; status and response time from a separate Langfuse API Nginx log; the last five minutes of aggregate observations and ClickHouse counters, read once a minute through a bounded read-only query; and each Langfuse container's CPU and memory from its cgroup.
- **What comes out:** the Langfuse tracing dashboard in Grafana, covering throughput, ingestion delay, failures, retries, queue use, API time and errors, ClickHouse disk and query time, and per-container use.
- **Who uses it:** you in Grafana, and the five Langfuse alerts through the same Kintsugi path as other alerts: failed or refused delivery, a queue above 80% for five minutes, ingestion p95 above 30 seconds with at least twenty completed observations, five API server errors in five minutes, and missing monitoring.
- **What it relies on:** the NAS collector, its Nginx log exporter and the minutely sampler feeding the node exporter. If the sampler stops, ingestion and ClickHouse panels go stale while collector panels remain.

## Outbound and DNS audit

Every new outbound connection is recorded in passing, so you can see which program reached where.

- **What goes in:** new connections from either host and DNS queries on the NAS; internal networks, tailnet names and local domain names are dropped.
- **What comes out:** the Network Activity dashboard by program, destination, country and blocked lookups. Its background filter hides Tailscale and Syncthing by default.
- **What it relies on:** allow-only logging. It never prompts or blocks, and VPN-confined downloads show only their tunnel endpoint. OpenSnitch is capped at 2G on both hosts, so a ballooning daemon is killed and restarted alone instead of taking the host's memory with it.

## Who hears about it

You are pinged about a repair only when its Pi session needs a decision, cannot run, or a problem outlasts its reminders; every run still leaves a summary in `repairs`. You also get a session for a workaround that probing finds unneeded when the NAS starts a system with a different `flake.lock`.

- **What goes in:** alert and objective rules for failed system and user services, degraded systems, heat, load, memory, disk, pool and drive health, backups, memory saves failing, a local model failing to answer, a silent NAS and flake inputs not finishing on schedule. An open question holds back its reminders while open, and a host's next problem waits until no agent works on its host.
- **What comes out:** Every run posts unpinged to `repairs`, leading with your part or that no action is needed; a history, not proof of a fix. A board task, pinged on Discord, when Pi asks, cannot run, or a problem stays broken a day later; a cannot-run task's answer starts no agent. A problem that keeps coming back reaches you after three tries.
- **Who uses it:** you, answering on the board and reading the repairs history; your answer or dismissal of a Pi question returns to that session, except on a cannot-run task, where answers start nothing.
- **What it relies on:** the board, or Discord if it fails; a recovered problem clears only once it stays recovered, which needs each host's load series still arriving. Quiet nightly tasks never ping or block. A stopped NAS warns no one.

## Runtime truth

Three checks keep a bad switch or a stale process from passing silently.

- **What goes in:** unit ordering for every switch, the last unsuccessful nightly build, and running desktop apps on beast.
- **What comes out:** a switch stops on an ordering cycle; `runtime-truth failed` shows failed units and the last failed job after a reboot; beast gets one restart notice per update.
- **Who uses it:** you when switching or checking failures, and beast's desktop session.
- **What it relies on:** generated systemd units and older user profile generations; it notifies only desktop apps in the current profile.
