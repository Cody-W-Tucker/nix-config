{ inputs, ... }:
{
  den.aspects.hermes-cody.nixos =
    { pkgs, ... }:
    {
      services.hermes-agent.extraPlugins = [
        (pkgs.runCommand "agenda" { } ''
          cp -R ${inputs.hermes-agenda} "$out"
          chmod -R u+w "$out"
        '')
      ];
    };
}
