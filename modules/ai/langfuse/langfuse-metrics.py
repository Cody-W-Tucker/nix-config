"""Publish aggregate Langfuse metrics to the node exporter's textfile collector."""

import json
import subprocess
import sys
import time
from pathlib import Path

CONTAINERS = (
    "langfuse-web",
    "langfuse-worker",
    "clickhouse",
    "postgres",
    "redis",
    "minio",
)
QUERY = """
SELECT
    count() / 5 AS observations_per_minute,
    countIf(end_time IS NOT NULL) AS completed,
    quantileExact(0.5)(dateDiff('millisecond', end_time, created_at)) / 1000 AS delay_median_seconds,
    quantileExact(0.95)(dateDiff('millisecond', end_time, created_at)) / 1000 AS delay_p95_seconds,
    (SELECT sum(bytes_on_disk) FROM system.parts
        WHERE active AND database = 'default') AS clickhouse_disk_bytes,
    (SELECT value FROM system.events
        WHERE event = 'SelectQuery') AS clickhouse_select_total,
    (SELECT value / 1000000 FROM system.events
        WHERE event = 'SelectQueryTimeMicroseconds') AS clickhouse_select_seconds_total
FROM default.events_core
WHERE created_at >= now() - INTERVAL 5 MINUTE AND is_deleted = 0
FORMAT JSONEachRow
"""


def docker(*args):
    return subprocess.check_output(["docker", *args], text=True, timeout=15)


def container_metrics():
    ids = docker("inspect", "--type=container", "--format={{.Id}}", *CONTAINERS)
    for name, cid in zip(CONTAINERS, ids.splitlines(), strict=True):
        group = Path("/sys/fs/cgroup/system.slice") / f"docker-{cid}.scope"
        cpu = dict(
            line.split() for line in (group / "cpu.stat").read_text().splitlines()
        )
        memory = int((group / "memory.current").read_text())
        yield f'langfuse_container_memory_bytes{{container="{name}"}} {memory}'
        yield f'langfuse_container_cpu_seconds_total{{container="{name}"}} {int(cpu["usage_usec"]) / 1e6}'


def main(directory):
    row = json.loads(
        docker(
            "exec",
            "clickhouse",
            "clickhouse-client",
            "--readonly=2",
            "--max_threads=1",
            "--max_execution_time=10",
            "--max_memory_usage=268435456",
            "--query",
            QUERY,
        )
    )
    lines = [
        f"langfuse_{key} {float(value)}"
        for key, value in row.items()
        if value is not None
        and (not key.startswith("delay_") or row.get("completed"))
    ]
    lines.extend(container_metrics())
    lines.append(f"langfuse_metrics_timestamp_seconds {int(time.time())}")
    temporary = directory / "langfuse.tmp"
    temporary.write_text("\n".join(lines) + "\n")
    temporary.replace(directory / "langfuse.prom")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
