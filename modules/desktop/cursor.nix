{ den, ... }:
{
  den.aspects.desktop.includes = [ den.aspects.cursor ];

  den.aspects.cursor.provides.to-users.homeManager = {
    kintsugi.needs.cursor = {
      experience = "Cursor is ready when I want it, since I pay for its subscription and it gives me Grok.";
      servedBy = [ "programs.cursor" ];
    };

    programs.cursor.enable = true;
  };
}
