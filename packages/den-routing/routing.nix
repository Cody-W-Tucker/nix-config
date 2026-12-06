{ flake }:
let
  self = builtins.getFlake flake;
  inputs = self.inputs // {
    inherit self;
  };
  den =
    (inputs.nixpkgs.lib.evalModules {
      modules = [
        inputs.den.flakeModule
        (inputs.import-tree (self.outPath + "/modules"))
      ];
      specialArgs = { inherit inputs; };
    }).config.den;
  routes =
    name: host:
    let
      captured = den.lib.capture.captureWithPathsWith {
        classes = [
          "nixos"
          "homeManager"
        ];
        root = den.lib.resolveEntity "host" { inherit host; };
        ctx = { inherit host; };
      };
      contributing = builtins.filter (entry: entry.hasClass && !entry.excluded) captured.entries;
      aspect = entry: builtins.concatStringsSep "." (entry."aspect-chain" ++ [ entry.name ]);
    in
    map (entry: "${name} ${aspect entry} (${entry.class})") contributing;
in
builtins.sort builtins.lessThan (
  builtins.concatLists (builtins.attrValues (builtins.mapAttrs routes den.hosts.x86_64-linux))
)
