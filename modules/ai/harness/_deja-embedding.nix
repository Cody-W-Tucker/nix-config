address:
let
  endpoint = import ../llama-swap/_endpoint.nix;
in
{
  DEJA_EMBED_URL = "http://${address}:${toString endpoint.port}/v1/embeddings";
  DEJA_EMBED_MODEL = "qwen3-embedding-0.6b";
  DEJA_EMBED_QUERY_PREFIX = "Instruct: Given a search query, retrieve relevant passages that answer the query\nQuery: ";
}
