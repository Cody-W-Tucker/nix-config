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
  contributions =
    name:
    let
      host = den.hosts.x86_64-linux.${name};
      captured = den.lib.capture.captureWithPathsWith {
        classes = [
          "nixos"
          "homeManager"
        ];
        root = den.lib.resolveEntity "host" { inherit host; };
        ctx = { inherit host; };
      };
    in
    map (entry: {
      aspect = builtins.concatStringsSep "." (entry."aspect-chain" ++ [ entry.name ]);
      inherit (entry) class;
    }) (builtins.filter (entry: entry.hasClass && !entry.excluded) captured.entries);
  reserved = [
    "includes"
    "nixos"
    "homeManager"
    "provides"
  ];
  collect =
    prefix: attrs:
    builtins.concatLists (map
      (name:
        let
          path =
            if prefix == "" then name else "${prefix}.${name}";
          value = attrs.${name};
        in
        if builtins.elem name reserved then
          [ ]
        else if builtins.isAttrs value then
          (if builtins.any (key: builtins.hasAttr key value) reserved then [ path ] else [ ])
          ++ collect path value
        else
          [ path ])
      (builtins.attrNames attrs));
in
{
  aspectPaths = collect "" den.aspects;
  hosts = builtins.mapAttrs (name: _: contributions name) den.hosts.x86_64-linux;
}
