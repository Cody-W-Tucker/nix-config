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

  releases = builtins.fromJSON (builtins.readFile ./releases.json);

  obsidianLinterPlugin = pkgs.fetchzip {
    url = "https://github.com/${releases.linter.owner}/${releases.linter.repo}/releases/download/${releases.linter.version}/${releases.linter.asset}";
    hash = releases.linter.hash;
  };

  mkReleasePlugin =
    {
      owner,
      repo,
      version,
      files,
    }:
    pkgs.runCommand "${repo}-${version}" { } (
      ''
        mkdir -p $out
      ''
      + lib.concatMapStrings (file: ''
        cp ${
          pkgs.fetchurl {
            url = "https://github.com/${owner}/${repo}/releases/download/${version}/${file}";
            hash = files.${file};
          }
        } $out/${file}
      '') (builtins.attrNames files)
    );

  obsidianRolloverDailyTodosPlugin = mkReleasePlugin releases.rollover;

  obsidianGitPlugin = mkReleasePlugin releases.git;

  sharedCommunityPlugins = [
    {
      pkg = obsidianLinterPlugin;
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
      hotkeys = import ./hotkeys.nix;
    };

    vaults = {
      Personal = {
        target = "${config.home.homeDirectory}/Knowledge/Personal";
        settings = withSharedSnippets {
          communityPlugins = sharedCommunityPlugins ++ [
            {
              pkg = obsidianRolloverDailyTodosPlugin;
              settings = builtins.fromJSON (builtins.readFile ./plugin-data/rollover-daily-todos-data.json);
            }
            {
              pkg = obsidianGitPlugin;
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
}
