{ inputs, ... }:
{
  den.aspects.hermes-cody.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (inputs.prompts.lib) artifacts hermes;
      soul = pkgs.runCommandLocal "hermes-SOUL.md" { } ''
        cat ${hermes.soulPrefix} > $out
        printf '\n' >> $out
        cat ${artifacts.soul} >> $out
        printf '\n' >> $out
        cat ${hermes.soulSuffix} >> $out
      '';
    in
    {
      environment.etc."hermes/skills/cognitive-assistant".source =
        pkgs.linkFarm "hermes-cognitive-assistant-skills"
          (
            map (name: {
              inherit name;
              path = artifacts.skills.directory + "/${name}";
            }) artifacts.skills.names
          );

      systemd.services.hermes-agent.preStart = lib.mkAfter ''
        ln -sfn ${soul} ${config.services.hermes-agent.stateDir}/.hermes/SOUL.md
      '';

      services.restic.backups.nas-files.paths = [
        "${config.codyos.site.user.home}/.local/share/cognitive-assistant"
      ];
    };
}
