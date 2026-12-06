{ den, inputs, ... }:
let
  today = inputs.self.lastModifiedDate;
in
{
  den.aspects.workarounds = {
    nixos = {
      imports = [ inputs.playbook.nixosModules.workarounds ];
      playbook = { inherit today; };
    };
    provides.to-users.homeManager = {
      imports = [ inputs.playbook.homeManagerModules.workarounds ];
      playbook = { inherit today; };
    };
  };

  den.default.includes = [ den.aspects.workarounds ];
}
