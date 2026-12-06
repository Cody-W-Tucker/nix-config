{
  writeShellApplication,
  coreutils,
  diffutils,
  git,
  gnused,
  jq,
  nix,
}:

writeShellApplication {
  name = "den-routing";
  runtimeInputs = [
    coreutils
    diffutils
    git
    gnused
    jq
    nix
  ];
  runtimeEnv.DEN_ROUTING = ./routing.nix;
  text = builtins.readFile ./den-routing.sh;
}
