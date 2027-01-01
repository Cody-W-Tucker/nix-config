{ den, inputs, ... }:
let
  today = inputs.self.lastModifiedDate;
in
{
  den.default.includes = [ den.aspects.workarounds ];

  den.aspects.workarounds = {
    nixos = {
      imports = [ inputs.kintsugi.nixosModules.workarounds ];
      kintsugi = { inherit today; };
    };

    provides.to-users.homeManager = {
      imports = [ inputs.kintsugi.homeManagerModules.workarounds ];
      kintsugi = { inherit today; };

      codyos.harness.skills = {
        kintsugi-coverage = "${inputs.kintsugi}/skills/kintsugi-coverage";
        kintsugi-needs = "${inputs.kintsugi}/skills/kintsugi-needs";
        kintsugi-repair = "${inputs.kintsugi}/skills/kintsugi-repair";
        kintsugi-workarounds = "${inputs.kintsugi}/skills/kintsugi-workarounds";
      };
    };
  };
}
