{
  fetchurl,
  lib,
  linkFarm,
  unstable,
  writeShellApplication,
}:

let
  cudaPkgs = import unstable.path {
    inherit (unstable.stdenv.hostPlatform) system;
    config = unstable.config // {
      allowUnfree = true;
      cudaSupport = true;
    };
  };
  python = cudaPkgs.python3.withPackages (ps: [
    ps.fastapi
    ps.sentence-transformers
    ps.uvicorn
  ]);
  model = linkFarm "hs-rerank-1-model" (
    lib.mapAttrsToList
      (name: hash: {
        inherit name;
        path = fetchurl {
          url = "https://huggingface.co/hindsight-ai/hs-rerank-1/resolve/6bc7caf42bfcd5873ed76309cd0785cb1f550f51/${name}";
          inherit hash;
        };
      })
      {
        "config.json" = "sha256-4lEJi53WSYsghrscIZNKdVy0FFkAG4D/wZuabZwDB0c=";
        "config_sentence_transformers.json" = "sha256-iuNxqgfcgCp9XwOFROt9SNS9bnUEPGJC/U2aUzbiiF0=";
        "model.safetensors" = "sha256-SjsNmlBd2f6BC/pBHiOkXDPWxtWAHhtoDzkO3qfbJ4I=";
        "sentence_bert_config.json" = "sha256-I6ojTvYCHVE831aUfAeqppdwANhdzR/UI/ZQszgqOco=";
        "tokenizer.json" = "sha256-YJ2PTAZ805UPiFlMWoAmFs6iRYI4Nu9YSO5PxAqrW28=";
        "tokenizer_config.json" = "sha256-V6ng8RKYcEeMtxHIoLNzTwShuEZ9VP/nFWPCocfNRYk=";
      }
  );
in
writeShellApplication {
  name = "hs-rerank";
  text = ''
    exec ${lib.getExe python} ${./server.py} "${model}" "$@"
  '';
}
