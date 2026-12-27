{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.context ];

  den.aspects.context = {
    meta.need = "My tools collect, curate and retrieve the context I need.";

    includes = with den.aspects; [
      hindsight
      hister
      karakeep
      miniflux
    ];
  };
}
