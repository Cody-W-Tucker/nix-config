let
  prometheus = {
    type = "prometheus";
    uid = "PBFA97CFB590B2093";
  };
  panel = id: title: unit: targets: {
    inherit id title targets;
    type = "timeseries";
    datasource = prometheus;
    gridPos = {
      w = 12;
      h = 8;
      x = if builtins.bitAnd id 1 == 1 then 0 else 12;
      y = 8 * (builtins.div (id - 1) 2);
    };
    fieldConfig.defaults = { inherit unit; };
  };
  series = refId: legendFormat: expr: {
    inherit refId legendFormat expr;
    datasource = prometheus;
  };
  latency =
    quantile:
    "histogram_quantile(${quantile}, sum by (le) (rate(langfuse_api_http_response_time_seconds_hist_bucket[$__rate_interval])))";
in
{
  uid = "langfuse-tracing";
  title = "Langfuse tracing";
  schemaVersion = 39;
  refresh = "1m";
  time = {
    from = "now-6h";
    to = "now";
  };
  panels = [
    (panel 1 "Throughput per minute · 5 min average" "short" [
      (series "A" "Observations stored" "langfuse_observations_per_minute")
      (series "B" "Spans accepted"
        ''60 * sum(rate(otelcol_receiver_accepted_spans{job="langfuse-collector"}[5m]))''
      )
      (series "C" "Spans exported"
        ''60 * sum(rate(otelcol_exporter_sent_spans{job="langfuse-collector"}[5m]))''
      )
    ])
    (panel 2 "Observation end to creation · last 5 min" "s" [
      (series "A" "Median" "langfuse_delay_median_seconds")
      (series "B" "p95" "langfuse_delay_p95_seconds")
    ])
    (panel 3 "Failed and refused spans · last 10 min" "short" [
      (series "A" "Refused"
        ''sum(increase(otelcol_receiver_refused_spans{job="langfuse-collector"}[10m]))''
      )
      (series "B" "Queue rejection"
        ''sum(increase(otelcol_exporter_enqueue_failed_spans{job="langfuse-collector"}[10m]))''
      )
      (series "C" "Export failed"
        ''sum(increase(otelcol_exporter_send_failed_spans{job="langfuse-collector"}[10m]))''
      )
      (series "D" "Receiver failed"
        ''sum(increase(otelcol_receiver_failed_spans{job="langfuse-collector"}[10m]))''
      )
    ])
    (panel 4 "Export queue utilization" "percentunit" [
      (series "A" "{{exporter}}"
        ''otelcol_exporter_queue_size{job="langfuse-collector",data_type="traces"} / otelcol_exporter_queue_capacity{job="langfuse-collector",data_type="traces"}''
      )
    ])
    (panel 5 "API request time through Nginx" "s" [
      (series "A" "Median" (latency "0.5"))
      (series "B" "p95" (latency "0.95"))
    ])
    (panel 6 "API errors per minute through Nginx" "short" [
      (series "A" "HTTP {{status}}"
        ''60 * sum by (status) (rate(langfuse_api_http_response_count_total{status=~"[45].."}[$__rate_interval]))''
      )
    ])
    (panel 7 "Container memory including cache" "bytes" [
      (series "A" "{{container}}" "langfuse_container_memory_bytes")
    ])
    (panel 8 "Container CPU cores" "short" [
      (series "A" "{{container}}" "rate(langfuse_container_cpu_seconds_total[5m])")
    ])
    (panel 9 "ClickHouse · active data on disk" "bytes" [
      (series "A" "Langfuse database" "langfuse_clickhouse_disk_bytes")
    ])
    (panel 10 "ClickHouse SELECT latency · last 5 min" "s" [
      (series "A" "Mean"
        "rate(langfuse_clickhouse_select_seconds_total[5m]) / rate(langfuse_clickhouse_select_total[5m])"
      )
    ])
    (panel 11 "Monitoring freshness" "s" [
      (series "A" "Sample age" "time() - langfuse_metrics_timestamp_seconds")
    ])
    (
      panel 12 "Collector retry messages · last 5 min" "short" [
        {
          refId = "A";
          legendFormat = "Retries";
          datasource = {
            type = "loki";
            uid = "loki";
          };
          expr = ''sum(count_over_time({job="systemd-journal",unit="opentelemetry-collector.service"} |= "Will retry" [5m]))'';
        }
      ]
      // {
        datasource = {
          type = "loki";
          uid = "loki";
        };
      }
    )
  ];
}
