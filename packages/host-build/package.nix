{
  writeShellApplication,
  nix,
  nix-diff,
  git,
  coreutils,
}:

writeShellApplication {
  name = "host-build";
  runtimeInputs = [
    nix
    nix-diff
    git
    coreutils
  ];
  text = ''
    set -euo pipefail

    repo="$(git rev-parse --show-toplevel)"
    base_rev=""
    for ref in "$@" origin/main main; do
      base_rev="$(git merge-base HEAD "$ref" 2>/dev/null || true)"
      [ -n "$base_rev" ] && break
    done

    toplevel() {
      echo "nixosConfigurations.$1.config.system.build.toplevel"
    }

    hosts_json="$(nix eval --json .#nixosConfigurations --apply builtins.attrNames)"
    mapfile -t hosts < <(printf '%s' "$hosts_json" | tr -d '[]"' | tr ',' '\n')
    if [ "''${#hosts[@]}" -eq 0 ]; then
      echo "Failed to enumerate hosts: empty host list" >&2
      exit 1
    fi

    targets=()
    for host in "''${hosts[@]}"; do
      head_drv="$(nix eval --raw ".#$(toplevel "$host").drvPath")"
      base_drv=""
      if [ -n "$base_rev" ]; then
        base_drv="$(nix eval --raw "git+file://$repo?rev=$base_rev#$(toplevel "$host").drvPath" 2>/dev/null || true)"
      fi

      if [ -n "$base_drv" ] && [ "$head_drv" = "$base_drv" ]; then
        echo "$host: unchanged from ''${base_rev:0:8}, not building"
        continue
      fi

      if [ -z "$base_drv" ]; then
        echo "$host: no base to compare against, building"
      else
        echo "$host: changed from ''${base_rev:0:8}, building"
        nix-diff "$base_drv" "$head_drv" 2>/dev/null | head -n 40 || true
      fi
      targets+=(".#$(toplevel "$host")")
    done

    if [ "''${#targets[@]}" -eq 0 ]; then
      echo "No host changed; nothing to build."
      exit 0
    fi
    nix build --no-link "''${targets[@]}"
  '';
}
