{
  writeShellApplication,
  nix,
  git,
  nixos-rebuild,
  openssh,
}:

writeShellApplication {
  name = "update";
  runtimeInputs = [
    nix
    git
    nixos-rebuild
    openssh
  ];
  text = ''
    set -euo pipefail

    deploy_nas=false
    if [ "''${1-}" = "--nas" ]; then
      deploy_nas=true
      shift
    fi
    if [ "$#" -ne 0 ]; then
      echo "Usage: update [--nas]" >&2
      exit 2
    fi

    cd /etc/nixos

    if [ -n "$(git status --porcelain)" ]; then
      echo "/etc/nixos has uncommitted changes. Have an agent ship them as a pull request, then run update again:" >&2
      git status --short >&2
      exit 1
    fi

    branch=$(git symbolic-ref --short HEAD)
    if [ "$branch" != main ]; then
      echo "/etc/nixos is on $branch, not main." >&2
      exit 1
    fi

    git fetch
    ahead=$(git log --oneline '@{upstream}..HEAD')
    if [ -n "$ahead" ]; then
      echo "/etc/nixos has commits that are not on GitHub's main. Have an agent ship them as a pull request, then run update again:" >&2
      echo "$ahead" >&2
      exit 1
    fi
    git merge --ff-only '@{upstream}'

    sudo nixos-rebuild switch

    if [ "$deploy_nas" = true ]; then
      # shellcheck disable=SC2016
      ssh -t nas 'cd /etc/nixos &&
        if [ -n "$(git status --porcelain)" ]; then
          echo "NAS /etc/nixos has uncommitted changes; not deploying:" >&2
          git status --short >&2
          exit 1
        fi &&
        branch=$(git symbolic-ref --short HEAD) &&
        if [ "$branch" != main ]; then
          echo "NAS /etc/nixos is on $branch, not main; not deploying." >&2
          exit 1
        fi &&
        git fetch &&
        ahead=$(git log --oneline @{upstream}..HEAD) &&
        if [ -n "$ahead" ]; then
          echo "NAS /etc/nixos has commits that are not on GitHub main; not deploying:" >&2
          echo "$ahead" >&2
          exit 1
        fi &&
        git pull --ff-only && sudo nixos-rebuild switch'
    fi
  '';
}
