{
  den.aspects.hermes-cody.nixos =
    { config, pkgs, ... }:
    let
      database = "${config.services.hermes-agent.stateDir}/crm/crm.db";
    in
    {
      environment.etc."hermes/skills/cli".source = pkgs.linkFarm "hermes-cli-skills" {
        "tools/crm-cli/SKILL.md" = "${pkgs.crm-cli.src}/skills/SKILL.md";
      };

      services.hermes-agent.extraPackages = [ pkgs.crm-cli ];

      systemd.services.hermes-agent = {
        environment.CRM_DB = database;
        serviceConfig = {
          StateDirectory = "hermes/crm";
          StateDirectoryMode = "2770";
        };
      };

      nas.backups.sqlite = [
        {
          name = "hermes";
          source = database;
          filename = "crm/crm.db";
        }
      ];
    };
}
