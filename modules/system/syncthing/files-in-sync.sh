folder=$(api "db/status?folder=Share")
connected=$(api "config/folders/Share" | jq -r --arg connected "$connected" '.devices[].deviceID | select(. as $id | $connected | split("\n") | index($id))')
stuck=$(jq '.pullErrors + (if .state == "error" then 1 else 0 end)' <<<"$folder")
waiting=0
if [ -n "$connected" ]; then
  waiting=$(jq '.needTotalItems' <<<"$folder")
fi
for device in $connected; do
  behind=$(api "db/completion?folder=Share&device=$device" | jq '.needItems + .needDeletes')
  waiting=$((waiting + behind))
done
echo $((stuck + waiting))
