{ den, ... }:
{
  den.aspects.knowledge.editor.includes = [ den.aspects.obsidian ];

  den.aspects.obsidian.provides.to-users.homeManager =
    {
      config,
      lib,
      pkgs,
      ...
    }:

    let
      sharedSnippets = [
        ./snippets/mermaid.css
        ./snippets/hide-inactive-comments.css
        ./snippets/tables.css
        ./snippets/print.css
      ];

      sharedCommunityPlugins = [
        {
          pkg = pkgs.obsidian-linter;
          settings = builtins.fromJSON (builtins.readFile ./plugin-data/obsidian-linter-data.json);
        }
      ];

      withSharedSnippets =
        settings:
        lib.mkMerge [
          {
            cssSnippets = lib.mkBefore sharedSnippets;
          }
          settings
        ];

      sharedCorePlugins = [
        "file-explorer"
        "global-search"
        "switcher"
        "graph"
        "backlink"
        "outgoing-link"
        "tag-pane"
        "properties"
        "daily-notes"
        "templates"
        "command-palette"
        "bases"
        "note-composer"
      ];
    in
    {
      kintsugi.needs.notes = {
        experience = "I think and keep client records in Obsidian, and agents know what's there.";
        servedBy = [ "programs.obsidian" ];
      };

      stylix.targets.obsidian = {
        vaultNames = [
          "Personal"
          "Base"
        ];

        fonts.override.sizes.applications = 16;
      };

      programs.obsidian = {
        enable = true;
        cli.enable = true;

        defaultSettings = {
          app = {
            propertiesInDocument = "hidden";
            promptDelete = false;
            trashOption = "none";
            showInlineTitle = false;
            vimMode = false;
          };

          corePlugins = sharedCorePlugins;
          communityPlugins = sharedCommunityPlugins;
          cssSnippets = sharedSnippets;
          hotkeys = import ./_hotkeys.nix;
        };

        vaults = {
          Personal = {
            target = "${config.home.homeDirectory}/Knowledge/Personal";
            settings = withSharedSnippets {
              communityPlugins = sharedCommunityPlugins ++ [
                {
                  pkg = pkgs.obsidian-rollover-daily-todos;
                  settings = builtins.fromJSON (builtins.readFile ./plugin-data/rollover-daily-todos-data.json);
                }
                {
                  pkg = pkgs.obsidian-git;
                  settings = builtins.fromJSON (builtins.readFile ./plugin-data/obsidian-git-data.json);
                }
              ];

              extraFiles = {
                "daily-notes.json".text = builtins.toJSON {
                  format = "YYYY/MM-MMMM/YYYY-MM-DD-dddd";
                  template = "Admin/Note Templates/daily";
                  folder = "Journal";
                };

                "templates.json".text = builtins.toJSON {
                  folder = "Admin/Note Templates";
                  dateFormat = "YYYY/MM-MMMM/YYYY-MM-DD-dddd";
                };
              };
            };
          };
          Base = {
            target = "${config.home.homeDirectory}/Knowledge/Base";
            settings = withSharedSnippets { };
          };
        };
      };

      xdg.desktopEntries."md.obsidian.Obsidian" = {
        name = "Obsidian";
        comment = "Knowledge base";
        exec = ''obsidian "obsidian://open?vault=Personal" %u'';
        icon = "obsidian";
        categories = [ "Office" ];
        mimeType = [ "x-scheme-handler/obsidian" ];
        settings.StartupWMClass = "md.obsidian.Obsidian";
      };
    };
}
