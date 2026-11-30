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
  diffutils,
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
    diffutils
  ];
  runtimeEnv.CODYOS_CHECK_ROUTING = ./routing.nix;
  text = builtins.readFile ./codyos-check.sh;
}
