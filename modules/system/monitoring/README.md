# Monitoring

Host and service observability on `nas` and `beast`, plus alert-driven incident repair. See [the Health book page](../../../docs/src/monitoring.md).

## External repositories

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [Cody-W-Tucker/kintsugi](https://github.com/Cody-W-Tucker/kintsugi) | Turns firing alerts into Pi repair runs and posts summaries to Msgboard | [escalate.nix](escalate.nix) |

## Files here

| Path | Purpose |
| --- | --- |
| [monitoring-stack.nix](monitoring-stack.nix) | Prometheus, Loki, Grafana, Alertmanager, and `collect-prometheus-targets` Den policy |
| [grafana-mcp.nix](grafana-mcp.nix) | Grafana MCP server for coding agents on `beast` and `nas` |
| [egress-audit.nix](egress-audit.nix), [_egress-parse.lua](_egress-parse.lua) | OpenSnitch outbound connection auditing and Loki log parsing |
| [escalate.nix](escalate.nix) | Kintsugi alert-to-repair escalation and `codyos.escalate.handledUnits` |
| [healthy-hosts.nix](healthy-hosts.nix) | Host CPU, memory, disk, and temperature alert definitions |
| [logging.nix](logging.nix) | Fluent Bit journal forwarding and node/user/SMART exporters |
| [runtime-truth.nix](runtime-truth.nix), [runtime-truth.py](runtime-truth.py), [_runtime-test.py](_runtime-test.py) | Boot-order verifier (`runtime-truth`) and stale-unit checks |
| [_ports.nix](_ports.nix) | Shared ports for Loki and user exporter |
| [_dashboards/](_dashboards/) | Grafana dashboards (`hardware-health.json`, `network-activity.json`) |
