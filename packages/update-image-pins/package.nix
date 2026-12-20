{
  writeShellApplication,
  go-containerregistry,
  python3,
  gh,
}:
writeShellApplication {
  name = "update-image-pins";
  runtimeInputs = [
    go-containerregistry.crane
    python3
    gh
  ];
  text = ''
    exec python3 ${./update.py}
  '';
  derivationArgs.postCheck = ''
    ${python3}/bin/python3 ${./.}/test_update.py
  '';
}
