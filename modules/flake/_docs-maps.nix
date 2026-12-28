{ inputs, pkgs }:
let
  inherit (pkgs) lib;
  inherit (inputs.self) nixosConfigurations;
  genInspect = import inputs.gen-inspect { };

  configured = {
    harness = lib.unique (
      lib.concatMap (
        host:
        lib.concatMap (home: builtins.attrNames home.programs.mcp.servers) (
          builtins.attrValues host.config.home-manager.users
        )
      ) (builtins.attrValues nixosConfigurations)
    );
    hermes = builtins.attrNames nixosConfigurations.nas.config.codyos.hermes-agent.services;
  };

  shapes = {
    "way in" = "round";
    agent = "hexagon";
    "comes back" = "round";
  };

  draw =
    name: map:
    let
      placed = lib.concatLists (builtins.attrValues map.standsFor) ++ map.unseen or [ ];
      missing = lib.subtractLists placed configured.${name};
      gone = lib.subtractLists configured.${name} placed;
      inspector = genInspect.mkInspector {
        register = lib.mapAttrs (_: boxes: lib.genAttrs boxes (_: { })) map.boxes;
        relations = map.arrows;
        declarations = [ ];
        model.verdict = _: "false";
        minted = {
          nodes = { };
          edges = [ ];
        };
      };
    in
    lib.throwIf (missing != [ ])
      "docs/maps.nix: the ${name} map does not place ${lib.concatStringsSep ", " missing}. Add each to standsFor under the name a person would use, then run `nix run .#docs-maps`."
      lib.throwIf
      (gone != [ ])
      "docs/maps.nix: the ${name} map still places ${lib.concatStringsSep ", " gone}, which is no longer configured. Remove it, then run `nix run .#docs-maps`."
      (inspector.render.mermaid { shapeOf = kind: shapes.${kind} or null; } inspector.facts);

  maps = pkgs.linkFarm "docs-maps" (
    lib.mapAttrs' (
      name: map: lib.nameValuePair "${name}.mmd" (pkgs.writeText "${name}.mmd" (draw name map))
    ) (import ../../docs/maps.nix)
  );
in
pkgs.writeShellApplication {
  name = "docs-maps";
  runtimeInputs = [
    pkgs.coreutils
    pkgs.diffutils
  ];
  text = ''
    if [ ! -f docs/maps.nix ]; then
      echo "Run docs-maps from the project root" >&2
      exit 1
    fi
    if [ "''${1:-}" = --check ]; then
      diff -r docs/src/maps ${maps} || {
        echo "docs/src/maps is out of date: run nix run .#docs-maps" >&2
        exit 1
      }
      exit 0
    fi
    rm -rf docs/src/maps
    mkdir -p docs/src/maps
    cp -L --no-preserve=mode ${maps}/* docs/src/maps/
  '';
}
