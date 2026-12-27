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
    nixos.codyos.outcomes.context = {
      need = "context";
      eval = "Hindsight, Hister, Karakeep, and Miniflux stay indexed and return relevant context using the resident embedding and reranker models.";
      target = {
        toward = "Higher retrieval relevance and faster recall across saved notes, bookmarks, and memory banks.";
      };
    };
  };
}
