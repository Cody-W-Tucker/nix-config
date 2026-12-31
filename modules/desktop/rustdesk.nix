{ den, ... }:
{
  den.aspects.desktop.includes = [ den.aspects.rustdesk ];

  den.aspects.rustdesk.provides.to-users.homeManager =
    { pkgs, ... }:
    {
      kintsugi.needs.remote-help = {
        experience = "I help other people on their computers from my desk.";
        servedBy = [ "home.packages.rustdesk" ];
      };

      home.packages = [ pkgs.rustdesk-flutter ];
    };
}
