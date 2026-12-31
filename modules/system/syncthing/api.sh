key=$(sed -n 's:.*<apikey>\(.*\)</apikey>.*:\1:p' "$SYNCTHING_CONFIG/config.xml")
api() {
  curl -fsS --max-time 30 -H @- -H "Host: localhost" "$SYNCTHING/rest/$1" <<<"X-API-Key: $key"
}
connected=$(api system/connections | jq -r '.connections | to_entries[] | select(.value.connected) | .key')
