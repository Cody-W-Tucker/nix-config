since=$(date -u -d '24 hours ago' +%FT%T)
for bank in cody jordan; do
  curl -fsS --max-time 30 "$HINDSIGHT/v1/default/banks/$bank/operations?type=retain&exclude_parents=true&limit=100"
done | jq -rs --arg since "$since" '
  [.[].operations[] | select(.updated_at > $since) | .status | select(. == "completed" or . == "failed")]
  | if length == 0 then empty else (map(select(. == "completed")) | length) * 100 / length | floor end'
