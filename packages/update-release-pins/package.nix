{
  writeShellApplication,
  python3,
  nix,
  cacert,
  path,
}:

writeShellApplication {
  name = "update-release-pins";
  runtimeInputs = [
    python3
    nix
    cacert
  ];
  runtimeEnv.SSL_CERT_FILE = "${cacert}/etc/ssl/certs/ca-bundle.crt";
  runtimeEnv.NIXPKGS_PATH = "${path}";
  derivationArgs.postCheck = ''
    UPDATE_RELEASE_PINS_SCRIPT=${./update-release-pins.py} ${python3}/bin/python3 -B ${./test_update_release_pins.py} -v
  '';
  text = ''
    exec ${python3}/bin/python3 ${./update-release-pins.py} "$@"
  '';
}
