# Print the first port in the dev range that nothing listens on (TCP or UDP,
# any address), followed by the HTTPS link nginx serves it at.
used="$(ss -Hltun | awk '{ sub(/.*:/, "", $5); print $5 }' | sort -u)"

for ((port = DEV_PORT_FIRST; port <= DEV_PORT_LAST; port++)); do
  if ! grep -qx "$port" <<<"$used"; then
    printf '%s https://dev-%s.%s\n' "$port" "$port" "$DEV_PORT_DOMAIN"
    exit 0
  fi
done

echo "dev-port: every port from $DEV_PORT_FIRST to $DEV_PORT_LAST is in use" >&2
exit 1
