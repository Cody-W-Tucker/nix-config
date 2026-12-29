{
  den.aspects.hermes-cody.nixos =
    { pkgs, ... }:
    let
      officialPlugins = pkgs.fetchFromGitHub {
        owner = "NousResearch";
        repo = "hermes-official-plugins";
        rev = "bedc9e74ef792864cd7198a8e43cedd5b585ace7";
        hash = "sha256-Dp9707nwpbsOe0N1hDuzvl7oHyP97G8puiNRQZz3bWs=";
      };
    in
    {
      services.hermes-agent.extraPlugins = [
        (pkgs.runCommand "advanced-delegation" { } ''
          cp -R ${officialPlugins}/advanced-delegation "$out"
          chmod -R u+w "$out"
        '')
      ];
    };
}
