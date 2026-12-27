{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.local-ai ];

  den.aspects.local-ai = {
    meta.need = "This machine can run local models, quickly and within its card.";

    includes = [ den.aspects.llama-swap ];
  };
}
