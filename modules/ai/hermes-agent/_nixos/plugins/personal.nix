{ config, pkgs, ... }:
let
  buildPlugin = import ./lib/build-plugin.nix pkgs;
  agenda = buildPlugin {
    name = "agenda";
    owner = "zzzubair";
    repo = "hermes-agenda";
    subdir = ".";
    rev = "28d6eceea3622a24a4b910dcd02a183ff504a140";
    hash = "sha256-JhwXcWQx3+qNeAc/0+I+t+D/tz6JVwOLqh0wI2uMWY4=";
    requiresHermes = "0.23.0";
  };
  engagements = buildPlugin {
    name = "engagements";
    owner = "latentoperator";
    repo = "hermes-engagements-plugin";
    subdir = ".";
    rev = "a74ae82b6e4a5b416ef93705dbd696e4bc138a62";
    hash = "sha256-pIAVCyaa4AlcweDwW5db0gXsDOjihlv0Wf9pigef7BM=";
    requiresHermes = "0.22.3";
  };
in
{
  services.hermes-agent = {
    extraPlugins = [
      agenda
      engagements
    ];
    extraPythonPackages = [ config.services.hermes-agent.package.python.pkgs.pyyaml ];
    settings.plugins.entries.agenda.settings.reminders = "off";
  };
}
