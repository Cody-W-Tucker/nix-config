curl -fsS --max-time 30 --get "$LOKI/loki/api/v1/query" \
  --data-urlencode "time=${AT:-$(date +%s)}" \
  --data-urlencode 'query=max(sum by (model) (count_over_time({unit="llama-swap.service"} |= "capacity: model=" | regexp "evict=\\[(?P<model>[^\\]]+)\\]" | model != "" [1h])))' |
  jq -r '.data.result[0].value[1] // 0'
