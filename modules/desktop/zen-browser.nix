{ den, inputs, ... }:
{
  den.aspects.desktop.includes = [ den.aspects.zen-browser ];

  den.aspects.zen-browser.provides.to-users.homeManager = {
    imports = [ inputs.zen-browser.homeModules.beta ];

    programs.zen-browser = {
      enable = true;
      setAsDefaultBrowser = true;
    };
  };
}
