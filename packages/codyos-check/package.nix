{
  writeShellApplication,
  git,
  jq,
  coreutils,
  gnused,
  gnugrep,
  gawk,
  nix,
  ast-grep,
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
    ast-grep
  ];
  runtimeEnv.CODYOS_CHECK_ROUTING = ./routing.nix;
  text = builtins.readFile ./codyos-check.sh;
}
