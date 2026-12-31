end=${AT:-$(date +%s)}
case $end in
  *[!0-9]*) end=$(date -ud "$end" +%s) ;;
esac
curl -fsS --max-time 30 --get "$LOKI/loki/api/v1/query_range" \
  --data-urlencode 'query={unit="llama-swap.service"} |= "capacity: model=" | regexp "evict=\\[(?P<evict>[^\\]]+)\\]"' \
  --data-urlencode "start=$((end - 3600))" \
  --data-urlencode "end=$end" \
  --data-urlencode "limit=5000" |
  jq -r '
    [.data.result[].values[][1]
     | capture("evict=\\[(?<victims>[^\\]]*)\\]")? // empty
     | [.victims | splits("\\s+")] | map(select(. != ""))]
    | flatten | sort | group_by(.) | map(length) | max // 0'
