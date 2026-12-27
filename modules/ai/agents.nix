{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.agents ];

  den.aspects.agents = {
    meta.need = "Autonomous agents work for me on my own hardware.";

    includes = with den.aspects; [
      agent-voice
      hermes-cody
      hermes-jordan
    ];
  };
}
