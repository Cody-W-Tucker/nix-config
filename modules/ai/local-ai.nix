{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.local-ai ];

  den.aspects.local-ai = {
    meta.need = "Local models and agents work for me on my own hardware.";

    includes = with den.aspects; [
      hermes-agent
      hindsight
      langfuse
      llama-swap
    ];
  };
}
