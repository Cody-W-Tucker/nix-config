{
  lib,
  fetchFromGitHub,
  python3Packages,
}:

python3Packages.buildPythonApplication {
  pname = "msgboard";
  version = "0.1.0-unstable-2026-12-28";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "huggingface";
    repo = "msgboard";
    rev = "3a362297fac4de720bb7cb0762a137cbcf848c5f";
    hash = "sha256-9xB7xmuHH1Op21+r9anTfOIuqR6xYAeVxh6Y47s4Km4=";
  };

  build-system = [ python3Packages.setuptools ];

  dependencies = with python3Packages; [
    fastapi
    httpx
    huggingface-hub
    markdown-it-py
    uvicorn
  ];

  passthru.updateScript = null;

  pythonImportsCheck = [
    "msgboard.client"
    "msgboard.server"
  ];

  meta = {
    description = "Message board for people and agents";
    homepage = "https://github.com/huggingface/msgboard";
    license = lib.licenses.asl20;
    mainProgram = "msgboard";
  };
}
