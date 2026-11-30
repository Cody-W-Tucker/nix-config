{
  writeShellApplication,
  git,
  jq,
  coreutils,
  gnused,
  gnugrep,
  gawk,
  nix,
}:

writeShellApplication {
  name = "codyos-check";
  runtimeInputs = [
    git
    jq
    coreutils
    gnused
    gnugrep
    gawk
    nix
  ];
  runtimeEnv.CODYOS_CHECK_ROUTING = ./routing.nix;
  text = builtins.readFile ./codyos-check.sh;
}
