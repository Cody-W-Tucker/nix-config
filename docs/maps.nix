let
  to =
    target: names:
    builtins.listToAttrs (
      map (name: {
        inherit name;
        value = [ target ];
      }) names
    );
in
{
  harness =
    let
      waysIn = [
        "terminal"
        "desktop app"
        "browser or phone"
      ];
      leaves = [
        "pull request"
        "Discord inbox note"
      ];
      standsFor = {
        "past sessions" = [ "deja" ];
        "your notes" = [ "qmd" ];
        "bookmarks and history" = [
          "karakeep"
          "hister"
        ];
        "web and docs" = [
          "exa"
          "firecrawl"
          "context7"
          "gh_grep"
          "nixos-option-search"
        ];
        "live metrics and logs" = [ "grafana" ];
        "dictation and captures" = [ "hex" ];
      };
      looksIn = builtins.attrNames standsFor;
    in
    {
      inherit standsFor;
      boxes = {
        "way in" = waysIn;
        agent = [ "coding agent" ];
        "looks in" = looksIn;
        "comes back" = leaves;
      };
      arrows = {
        starts = to "coding agent" waysIn;
        "looks in"."coding agent" = looksIn;
        leaves."coding agent" = leaves;
      };
    };

  hermes =
    let
      waysIn = [
        "desktop app"
        "Discord"
        "your web page"
      ];
      household = {
        home = [ "home-assistant" ];
        recipes = [ "mealie" ];
        budget = [ "budget" ];
        documents = [ "paperless" ];
        "the web" = [ "firecrawl" ];
      };
      yours = {
        "notes, feeds and bookmarks" = [
          "qmd"
          "reading"
          "karakeep"
        ];
        "email and calendar" = [ "google-workspace" ];
        clients = [ "crm" ];
        "coding work" = [
          "opencode"
          "github"
          "deja"
        ];
      };
    in
    {
      standsFor = household // yours;
      unseen = [
        "local-models"
        "langfuse"
        "hindsight"
      ];
      boxes = {
        "way in" = waysIn ++ [ "Jordan's web page" ];
        agent = [
          "your Hermes"
          "Jordan's Hermes"
        ];
        shared = [ "household" ];
        "for you both" = builtins.attrNames household;
        "only yours" = builtins.attrNames yours;
      };
      arrows = {
        asks = to "your Hermes" waysIn // to "Jordan's Hermes" [ "Jordan's web page" ];
        reaches = {
          "your Hermes" = [ "household" ] ++ builtins.attrNames yours;
          "Jordan's Hermes" = [ "household" ];
        };
        includes.household = builtins.attrNames household;
      };
    };
}
