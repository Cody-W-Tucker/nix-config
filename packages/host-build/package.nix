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

    toplevel() {
      echo "nixosConfigurations.$1.config.system.build.toplevel"
    }

    hosts_json="$(nix eval --json .#nixosConfigurations --apply builtins.attrNames)"
    mapfile -t hosts < <(printf '%s' "$hosts_json" | tr -d '[]"' | tr ',' '\n')
    if [ "''${#hosts[@]}" -eq 0 ]; then
      echo "Failed to enumerate hosts: empty host list" >&2
      exit 1
    fi

    targets=(.#checks.x86_64-linux.{formatting,statix,deadnix,lint})
    for host in "''${hosts[@]}"; do
      targets+=(".#$(toplevel "$host")")
    done

    if nix build --no-link "''${targets[@]}"; then
      exit 0
    else
      status=$?
    fi

    repo="$(git rev-parse --show-toplevel)" || exit "$status"
    for ref in "$@" origin/main main; do
      base_rev="$(git merge-base HEAD "$ref" 2>/dev/null)" || continue
      for host in "''${hosts[@]}"; do
        attr="$(toplevel "$host").drvPath"
        head_drv="$(nix eval --raw ".#$attr")" || continue
        base_drv="$(nix eval --raw "git+file://$repo?rev=$base_rev#$attr")" || continue
        [ "$head_drv" != "$base_drv" ] || continue
        echo "$host: changed from ''${base_rev:0:8}"
        nix-diff "$base_drv" "$head_drv" 2>/dev/null | head -n 40 || true
      done
      break
    done
    exit "$status"
  '';
}
