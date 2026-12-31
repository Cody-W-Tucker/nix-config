{ den, ... }:
{
  den.aspects.desktop.includes = [ den.aspects.chromium ];

  den.aspects.chromium.provides.to-users.homeManager = {
    kintsugi.needs.web-apps = {
      experience = "Home apps and AI chats open in their own windows, apart from my browser.";
      servedBy = [ "programs.chromium" ];
    };

    programs.chromium = {
      enable = true;
      commandLineArgs = [ "--load-media-router-component-extension=1" ];
    };
  };
}
