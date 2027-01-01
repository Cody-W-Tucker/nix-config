let
  runbook = "Open Langfuse tracing in Grafana. Compare incoming and exported spans, queue usage, API failures and ClickHouse timings.";
in
{
  delivery-failed = {
    expr = ''sum by (host) (increase({job="langfuse-collector",__name__=~"otelcol_(receiver_(refused|failed)|exporter_(send_failed|enqueue_failed))_spans"}[10m])) > 0'';
    summary = "The collector reported failed or refused spans. Langfuse may have gaps in agent traces.";
    inherit runbook;
  };
  queue-full = {
    expr = ''max by (host) (otelcol_exporter_queue_size{job="langfuse-collector",data_type="traces"} / otelcol_exporter_queue_capacity{job="langfuse-collector",data_type="traces"}) > 0.8'';
    for = "5m";
    summary = "The Langfuse export queue has stayed above 80% for five minutes. New spans may be lost if it fills.";
    inherit runbook;
  };
  ingestion-slow = {
    expr = "langfuse_delay_p95_seconds > 30 and langfuse_completed >= 20 and (time() - langfuse_metrics_timestamp_seconds < 180)";
    for = "5m";
    summary = "Langfuse ingestion p95 has exceeded 30 seconds for five minutes. Recent traces may arrive late.";
    inherit runbook;
  };
  api-errors = {
    expr = ''sum by (host) (increase(langfuse_api_http_response_count_total{status=~"5.."}[5m])) >= 5'';
    summary = "The Langfuse API returned repeated server errors in the last five minutes. Trace uploads or queries may have failed.";
    inherit runbook;
  };
  metrics-missing = {
    expr = ''up{job="langfuse-collector"} == 0 or absent(up{job="langfuse-collector"}) or time() - langfuse_metrics_timestamp_seconds > 180 or absent(langfuse_metrics_timestamp_seconds) or absent(langfuse_api_parse_errors_total)'';
    for = "5m";
    summary = "Langfuse monitoring is incomplete. Check the collector, langfuse-metrics and the Nginx log exporter.";
    inherit runbook;
  };
}
