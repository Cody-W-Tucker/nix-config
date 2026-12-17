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

recover() {
  dest=$1
  parent=$(dirname "$dest")
  if [ -d "$parent" ]; then
    for stale in "$parent"/.seed-tmp.*; do
      if [ -e "$stale" ]; then
        rm -rf "$stale"
      fi
    done
  fi
  trash=$dest.seed-trash
  if [ -e "$trash" ]; then
    if [ -e "$dest" ]; then
      rm -rf "$trash"
    else
      mv "$trash" "$dest"
    fi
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
    trash=$dest.seed-trash
    rm -rf "$trash"
    if [ -e "$dest" ]; then
      mv "$dest" "$trash"
    fi
    mv "$tmp" "$dest"
    tmp=""
    rm -rf "$trash"
  else
    cp "$src" "$tmp/item"
    chmod u+w "$tmp/item"
    mv "$tmp/item" "$dest"
    rm -rf "$tmp"
    tmp=""
  fi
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
  recover "$live"
  recover "$recorded"
  if [ -e "$live" ] && same "$live" "$src"; then
    record "$src" "$recorded"
  elif [ ! -e "$recorded" ]; then
    if [ ! -e "$live" ]; then
      install_copy "$src" "$live"
      record "$src" "$recorded"
    fi
  elif [ -e "$live" ] && same "$live" "$recorded"; then
    install_copy "$src" "$live"
    record "$src" "$recorded"
  fi
done
