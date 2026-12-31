set -euo pipefail
since=$(date -u -d '24 hours ago' +%s)
stuck=$(date -u -d '1 hour ago' +%s)
for bank in cody jordan; do
  offset=0
  while :; do
    page=$(curl -fsS --max-time 30 "$HINDSIGHT/v1/default/banks/$bank/operations?type=retain&exclude_parents=true&limit=100&offset=$offset")
    out=$(printf '%s' "$page" | jq -r --argjson since "$since" --argjson stuck "$stuck" '
      def epoch:
        capture("^(?<y>[0-9]{4})-(?<mo>[0-9]{2})-(?<d>[0-9]{2})[T ](?<h>[0-9]{2}):(?<mi>[0-9]{2}):(?<s>[0-9]{2})(\\.[0-9]+)?(?<off>Z|[+-][0-9]{2}:[0-9]{2}(:[0-9]{2})?)?$")
        | ([(.y | tonumber), (.mo | tonumber) - 1, (.d | tonumber), (.h | tonumber), (.mi | tonumber), (.s | tonumber)] | mktime) as $base
        | .off as $off
        | if $off == null or $off == "Z" then $base
          else ($off | capture("^(?<sign>[+-])(?<oh>[0-9]{2}):(?<om>[0-9]{2})(?::(?<os>[0-9]{2}))?$")) as $o
            | $base - ((if $o.sign == "-" then -1 else 1 end) * (($o.oh | tonumber) * 3600 + ($o.om | tonumber) * 60 + (($o.os // "0") | tonumber)))
          end;
      (.operations // []) as $ops
      | ($ops[]? | (.created_at | epoch) as $e | select($e > $since and (.status == "completed" or .status == "failed" or ($e < $stuck and (.status == "pending" or .status == "processing")))) | .status),
        (if ($ops | length) < 100 then "STOP"
         elif (($ops | map(.created_at | epoch) | max) <= $since) then "STOP"
         else "MORE" end)')
    if [[ $out == *$'\n'* ]]; then
      printf '%s\n' "${out%$'\n'*}"
    fi
    case ${out##*$'\n'} in
      STOP) break ;;
      MORE) ;;
      *) exit 1 ;;
    esac
    offset=$((offset + 100))
  done
done | jq -Rrs '
  (split("\n") | map(select(length > 0))) as $s
  | if ($s | length) == 0 then empty else ($s | map(select(. == "completed")) | length) * 100 / ($s | length) | floor end'
