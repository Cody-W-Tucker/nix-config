folder=$(api "db/status?folder=Share")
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
