{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.hermes-agent;
  crmDir = "${cfg.stateDir}/crm";
  ldLibraryPath = lib.concatStringsSep ":" [
    "/run/opengl-driver/lib"
    "/run/current-system/sw/lib"
    (lib.makeLibraryPath [ pkgs.libopus ])
  ];
in

{
  services.hermes-agent.extraPackages = [ pkgs.crm-cli ];
  environment.etc."hermes/starter-skills/cli".source = pkgs.linkFarm "hermes-cli-starter-skills" {
    "tools/crm-cli/SKILL.md" = "${pkgs.crm-cli.src}/skills/SKILL.md";
  };

  systemd.tmpfiles.rules = [
    "d ${crmDir} 2770 ${cfg.user} ${cfg.group} - -"
  ];
  codyos.hermes-agent.sandbox.binds = [
    {
      src = crmDir;
      readonly = false;
    }
  ];

  systemd.services.hermes-agent = {
    environment = {
      CRM_DB = "${crmDir}/crm.db";
      LD_LIBRARY_PATH = ldLibraryPath;
    };
    serviceConfig.TimeoutStopSec = lib.mkDefault 210;
  };
}
