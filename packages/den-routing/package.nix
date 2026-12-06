{
  writeShellApplication,
  coreutils,
  diffutils,
  git,
  gnused,
  jq,
}:

writeShellApplication {
  name = "den-routing";
  runtimeInputs = [
    coreutils
    diffutils
    git
    gnused
    jq
  ];
  runtimeEnv.DEN_ROUTING = ./routing.nix;
  text = builtins.readFile ./den-routing.sh;
}
