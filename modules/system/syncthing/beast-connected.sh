if [ -n "$connected" ]; then
  echo 1
else
  curl -fsS --max-time 30 --get "$PROMETHEUS/api/v1/query" --data-urlencode 'query=up{job="client", host="beast"} == 1' |
    jq -r '.data.result[] | 0'
fi
