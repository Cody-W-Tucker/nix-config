{
  writeShellApplication,
  nix,
  nix-diff,
  git,
  coreutils,
  python3,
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

    hosts_raw="$(nix eval --raw .#nixosConfigurations --apply 'hosts: builtins.concatStringsSep "\n" (builtins.attrNames hosts)')"
    if [ -z "$hosts_raw" ]; then
      echo "Failed to enumerate hosts: empty host list" >&2
      exit 1
    fi
    mapfile -t hosts <<< "$hosts_raw"

    checks_raw="$(nix eval --raw .#checks.x86_64-linux --apply 'checks: builtins.concatStringsSep "\n" (builtins.attrNames checks)')"
    if [ -z "$checks_raw" ]; then
      echo "Failed to enumerate checks: empty check list" >&2
      exit 1
    fi
    mapfile -t checks <<< "$checks_raw"

    targets=()
    for check in "''${checks[@]}"; do
      targets+=(".#checks.x86_64-linux.$check")
    done
    for host in "''${hosts[@]}"; do
      targets+=(".#$(toplevel "$host")")
    done

    if nix build --no-link "''${targets[@]}"; then
      first_system=$(nix eval --raw ".#$(toplevel "''${hosts[0]}").outPath")
      ${python3}/bin/python3 ${../../modules/observability/_runtime-test.py} ${../../modules/observability/runtime-truth.py} "$first_system/sw/bin/runtime-truth"
      for host in "''${hosts[@]}"; do
        echo "$host: checking candidate systemd boot ordering"
        system=$(nix eval --raw ".#$(toplevel "$host").outPath")
        tool="$system/sw/bin/runtime-truth"
        SYSTEMD_UNIT_PATH="$system/etc/systemd/system" "$tool" verify default.target
      done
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
