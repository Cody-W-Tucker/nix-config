{
  inputs.codyos.url = "git+file:///etc/nixos";

  outputs =
    { codyos, ... }:
    let
      system = "x86_64-linux";
      lab = import ./lab.nix;
      inputs = codyos.inputs // {
        self = codyos;
      };
      lib = inputs.nixpkgs.lib;
      nixpkgs =
        assert lib.assertMsg (
          lab.channel == "stable" || lab.channel == "unstable"
        ) "lab.nix channel must be \"stable\" or \"unstable\"";
        assert lib.assertMsg (
          (lab ? host) != (lab ? aspects)
        ) "lab.nix must set exactly one of host or aspects";
        if lab.channel == "unstable" then inputs.nixpkgs-unstable else inputs.nixpkgs;
      den =
        (nixpkgs.lib.evalModules {
          modules = [
            inputs.den.flakeModule
            (inputs.import-tree (codyos.outPath + "/modules"))
          ];
          specialArgs = { inherit inputs; };
        }).config.den;
      pkgs = import nixpkgs {
        inherit system;
        overlays = [ codyos.overlays.default ];
      };
      system-under-test =
        if lab ? host then
          [ den.hosts.${system}.${lab.host}.mainModule ]
        else
          map (den.lib.aspects.resolve "nixos") (lab.aspects den.aspects);
      bench = pkgs.testers.runNixOSTest {
        inherit (lab) name;
        skipLint = true;
        skipTypeCheck = true;
        globalTimeout = 14400;
        node = {
          pkgsReadOnly = false;
          specialArgs = {
            inherit inputs;
            self = codyos;
          };
        };
        nodes.machine.imports = system-under-test ++ [ ./stubs.nix ];
        testScript = builtins.readFile ./scenario.py;
      };
    in
    {
      checks.${system}.lab = bench;
      packages.${system}.driver = bench.driver;
    };
}
