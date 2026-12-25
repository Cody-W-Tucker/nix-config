{
  writeShellApplication,
  nix,
  nix-diff,
  git,
  coreutils,
  gawk,
  gnused,
  python3,
}:

writeShellApplication {
  name = "host-build";
  runtimeInputs = [
    nix
    nix-diff
    git
    coreutils
    gawk
    gnused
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

    log="$(mktemp)"
    trap 'rm -f "$log"' EXIT
    if nix build --no-link --keep-going "''${targets[@]}" 2>&1 | tee "$log" >&2; then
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

    q="'"
    failed=()
    drv=""
    while IFS= read -r line || [ -n "$line" ]; do
      case "$line" in
        *"error: builder for $q"*)
          d="''${line#*builder for "$q"}"
          failed+=("''${d%%"$q"*}")
          ;;
        *"error: Cannot build $q"*)
          d="''${line#*Cannot build "$q"}"
          drv="''${d%%"$q"*}"
          ;;
        *"Reason: builder failed"*)
          [ -z "$drv" ] || failed+=("$drv")
          drv=""
          ;;
        *"Reason:"*) drv="" ;;
      esac
    done < "$log"
    [ "''${#failed[@]}" -gt 0 ] || exit "$status"

    mapfile -t failed < <(printf '%s\n' "''${failed[@]}" | sort -u)
    echo
    echo "Failed builds: ''${#failed[@]} (unique)"
    repo="$(git rev-parse --show-toplevel)" || exit "$status"
    closure="$(mktemp)"
    trap 'rm -f "$log" "$closure"' EXIT
    closure_complete=0
    for ref in "$@" origin/main main; do
      base_rev="$(git merge-base HEAD "$ref" 2>/dev/null)" || continue
      closure_complete=1
      for host in "''${hosts[@]}"; do
        if ! base_drv="$(nix eval --raw "git+file://$repo?rev=$base_rev#$(toplevel "$host").drvPath" 2>/dev/null)"; then
          closure_complete=0
          continue
        fi
        nix-store --query --requisites "$base_drv" >> "$closure" || closure_complete=0
      done
      for check in "''${checks[@]}"; do
        if ! base_drv="$(nix eval --raw "git+file://$repo?rev=$base_rev#checks.x86_64-linux.$check.drvPath" 2>/dev/null)"; then
          closure_complete=0
          continue
        fi
        nix-store --query --requisites "$base_drv" >> "$closure" || closure_complete=0
      done
      if ! base_hosts_raw="$(nix eval --raw "git+file://$repo?rev=$base_rev#nixosConfigurations" --apply 'hosts: builtins.concatStringsSep "\n" (builtins.attrNames hosts)' 2>/dev/null)"; then
        closure_complete=0
        base_hosts_raw=""
      fi
      if [ -n "$base_hosts_raw" ]; then
        mapfile -t base_hosts <<< "$base_hosts_raw"
        for host in "''${base_hosts[@]}"; do
          if ! base_drv="$(nix eval --raw "git+file://$repo?rev=$base_rev#$(toplevel "$host").drvPath" 2>/dev/null)"; then
            closure_complete=0
            continue
          fi
          nix-store --query --requisites "$base_drv" >> "$closure" || closure_complete=0
        done
      else
        closure_complete=0
      fi
      if ! base_checks_raw="$(nix eval --raw "git+file://$repo?rev=$base_rev#checks.x86_64-linux" --apply 'checks: builtins.concatStringsSep "\n" (builtins.attrNames checks)' 2>/dev/null)"; then
        closure_complete=0
        base_checks_raw=""
      fi
      if [ -n "$base_checks_raw" ]; then
        mapfile -t base_checks <<< "$base_checks_raw"
        for check in "''${base_checks[@]}"; do
          if ! base_drv="$(nix eval --raw "git+file://$repo?rev=$base_rev#checks.x86_64-linux.$check.drvPath" 2>/dev/null)"; then
            closure_complete=0
            continue
          fi
          nix-store --query --requisites "$base_drv" >> "$closure" || closure_complete=0
        done
      else
        closure_complete=0
      fi
      break
    done
    for drv in "''${failed[@]}"; do
      name="$(basename "$drv" .drv)"
      name="''${name#*-}"
      pname="$(sed -E 's/-[0-9].*$//' <<< "$name")"
      echo "== $name"
      matches="$(awk -v exact="$name.drv" -v p="$pname-" '
        { n = $0; sub(/^\/nix\/store\/[a-z0-9]+-/, "", n) }
        n == exact { print 0, $0; next }
        index(n, p) == 1 && substr(n, length(p) + 1) ~ /^[0-9].*\.drv$/ { print 1, $0 }
      ' "$closure" | sort -u)"
      base=""
      ambiguous=()
      if [ -n "$matches" ]; then
        best_pri="$(head -n 1 <<< "$matches" | cut -d" " -f1)"
        while IFS= read -r cand; do
          [ "$(cut -d" " -f1 <<< "$cand")" = "$best_pri" ] && ambiguous+=("$(cut -d" " -f2- <<< "$cand")")
        done <<< "$matches"
        [ "''${#ambiguous[@]}" -eq 1 ] && base="''${ambiguous[0]}"
      fi
      if [ "''${#ambiguous[@]}" -gt 1 ]; then
        echo "   ambiguous base match: ''${#ambiguous[@]} candidates"
        for cand in "''${ambiguous[@]}"; do
          echo "     $(basename "$cand" .drv)"
        done
      elif [ -z "$base" ]; then
        if [ "$closure_complete" -eq 1 ]; then
          echo "   not in the base closure: new in this change"
        else
          echo "   not found in the base closure (incomplete)"
        fi
      elif [ "$base" = "$drv" ]; then
        echo "   unchanged from the base: it fails there too"
      else
        echo "   changed from $(basename "$base" .drv | cut -d- -f2-):"
        timeout 120 nix-diff "$base" "$drv" 2>/dev/null | head -n 40 || true
      fi
    done
    exit "$status"
  '';
}
