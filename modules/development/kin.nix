{ den, inputs, ... }:
{
  den.aspects.harness.includes = [ den.aspects.kin ];

  den.aspects.kin.provides.to-users.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ inputs.kintsugi.packages.${pkgs.stdenv.hostPlatform.system}.kin ];

      codyos.harness.skills = {
        kintsugi-coverage = "${inputs.kintsugi}/skills/kintsugi-coverage";
        kintsugi-needs = "${inputs.kintsugi}/skills/kintsugi-needs";
        kintsugi-repair = "${inputs.kintsugi}/skills/kintsugi-repair";
        kintsugi-workarounds = "${inputs.kintsugi}/skills/kintsugi-workarounds";
      };
    };
}
