curl -fsS --max-time 30 --get "$LLAMA_SWAP/api/metrics/activity" \
  --data-urlencode "limit=999" --data-urlencode "start=$(date -u -d '2 hours ago' +%FT%TZ)" |
  jq -r '
    [.data[] | select(.resp_status_code == 200 or .resp_status_code >= 500)]
    | group_by(.model)
    | map((map(select(.resp_status_code == 200)) | length) * 100 / length | floor)
    | min // empty'
