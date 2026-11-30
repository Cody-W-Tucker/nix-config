{
  writeShellApplication,
  git,
  jq,
  coreutils,
  gnused,
  gnugrep,
  gawk,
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
  ];
  runtimeEnv.CODYOS_CHECK_ROUTING = ./routing.nix;
  text = builtins.readFile ./codyos-check.sh;
}
