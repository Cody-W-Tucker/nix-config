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
  classNames = [
    "nixos"
    "homeManager"
  ];
  contributions =
    name:
    let
      host = den.hosts.x86_64-linux.${name};
      captured = den.lib.capture.captureWithPathsWith {
        classes = classNames;
        root = den.lib.resolveEntity "host" { inherit host; };
        ctx = { inherit host; };
      };
    in
    map (entry: {
      aspect = builtins.concatStringsSep "." (entry."aspect-chain" ++ [ entry.name ]);
      inherit (entry) class;
    }) (builtins.filter (entry: entry.hasClass && !entry.excluded) captured.entries);
  isStructural = k: den.lib.aspects.fx.keyClassification.isStructuralKey k || k == "user";
  isPipe = k: (den.lib.aspects.fx.keyClassification.pipeRegistry or { }) ? ${k};
  hasRealContent =
    v:
    builtins.isAttrs v
    &&
      builtins.length (builtins.filter (k: builtins.substring 0 2 k != "__") (builtins.attrNames v)) != 0;
  definesBehavior =
    value:
    let
      names = builtins.attrNames value;
    in
    builtins.any (k: builtins.elem k classNames) names
    || (builtins.elem "includes" names && builtins.length value.includes != 0)
    || (builtins.elem "provides" names && hasRealContent value.provides);
  collect =
    prefix: attrs:
    builtins.concatLists (
      map (
        name:
        let
          path = if prefix == "" then name else "${prefix}.${name}";
          value = attrs.${name};
        in
        if isStructural name || isPipe name || builtins.elem name classNames then
          [ ]
        else if builtins.isAttrs value then
          (if definesBehavior value then [ path ] else [ ]) ++ collect path value
        else
          [ path ]
      ) (builtins.attrNames attrs)
    );
in
{
  aspectPaths = collect "" den.aspects;
  hosts = builtins.mapAttrs (name: _: contributions name) den.hosts.x86_64-linux;
}
