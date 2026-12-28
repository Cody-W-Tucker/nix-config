{ den, ... }:
{
  den.aspects.desktop.includes = [ den.aspects.obs-studio ];

  den.aspects.obs-studio.provides.to-users.homeManager = {
    playbook.needs.demos = {
      experience = "I record my screen for demos.";
      servedBy = [ "programs.obs-studio" ];
    };

    programs.obs-studio.enable = true;
  };
}
