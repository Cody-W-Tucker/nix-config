#!/usr/bin/env bash
set -eu

home=$1
shift

tmp=""
cleanup() {
  if [ -n "$tmp" ]; then
    rm -rf "$tmp"
  fi
}
trap cleanup EXIT

same() {
  if [ -d "$1" ] && [ -d "$2" ]; then
    diff -rq "$1" "$2" >/dev/null 2>&1
  elif [ -f "$1" ] && [ -f "$2" ]; then
    cmp -s "$1" "$2"
  else
    return 1
  fi
}

install_copy() {
  src=$1
  dest=$2
  parent=$(dirname "$dest")
  mkdir -p "$parent"
  tmp=$(mktemp -d "$parent/.seed-tmp.XXXXXX")
  if [ -d "$src" ]; then
    cp -R "$src/." "$tmp/"
    chmod -R u+w "$tmp"
    rm -rf "$dest"
    mv "$tmp" "$dest"
  else
    cp "$src" "$tmp/item"
    chmod u+w "$tmp/item"
    mv "$tmp/item" "$dest"
    rm -rf "$tmp"
  fi
  tmp=""
}

record() {
  src=$1
  dest=$2
  if [ -e "$dest" ] && same "$src" "$dest"; then
    return 0
  fi
  install_copy "$src" "$dest"
}

for item in "$@"; do
  dest_rel=${item%%=*}
  src=${item#*=}
  live=$home/$dest_rel
  recorded=$home/.seeds/$dest_rel
  if [ ! -e "$recorded" ]; then
    if [ ! -e "$live" ]; then
      install_copy "$src" "$live"
      record "$src" "$recorded"
    fi
  elif [ -e "$live" ] && same "$live" "$recorded" && ! same "$live" "$src"; then
    install_copy "$src" "$live"
    record "$src" "$recorded"
  fi
done
