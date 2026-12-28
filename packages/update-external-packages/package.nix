{
  writeShellApplication,
  jq,
  nix,
  nix-update,
}:

writeShellApplication {
  name = "update-external-packages";
  runtimeInputs = [
    jq
    nix
    nix-update
  ];
  text = ''
    packages=$(nix eval --json .#packages.x86_64-linux --apply \
      'p: builtins.filter (name: let pkg = builtins.getAttr name p; in pkg ? updateScript && pkg.updateScript != null) (builtins.attrNames p)')
    nixpkgs=$(nix eval --impure --raw --expr \
      '(builtins.getFlake (toString ./.)).inputs.nixpkgs-unstable.outPath')
    export NIX_PATH="nixpkgs=$nixpkgs"
    for package in $(jq -r '.[]' <<< "$packages"); do
      echo "Updating $package"
      nix-update --flake --use-update-script "$package"
    done
  '';
}
