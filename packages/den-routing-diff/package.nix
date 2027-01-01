{
  writeShellApplication,
  coreutils,
  diffutils,
  gawk,
  git,
  jq,
  nix,
}:

writeShellApplication {
  name = "den-routing-diff";
  runtimeInputs = [
    coreutils
    diffutils
    gawk
    git
    jq
    nix
  ];
  runtimeEnv.DEN_ROUTING = ./routing.nix;
  text = builtins.readFile ./den-routing-diff.sh;
}
