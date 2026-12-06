{ den, inputs, ... }:
let
  today = inputs.self.lastModifiedDate;
in
{
  den.aspects.workarounds = {
    nixos =
      { host, ... }:
      {
        imports = [ inputs.playbook.nixosModules.workarounds ];
        playbook = {
          inherit today;
          needs = inputs.playbook.lib.denNeeds host;
        };
      };
    provides.to-users.homeManager = {
      imports = [ inputs.playbook.homeManagerModules.workarounds ];
      playbook = { inherit today; };
    };
  };

  den.default.includes = [ den.aspects.workarounds ];
}
