let
  pname = "langfuse";
  version = "4.15.2";
  format = "wheel";
in
{
  inherit pname version format;
  src =
    fetchPypi:
    fetchPypi {
      inherit pname version format;
      dist = "py3";
      python = "py3";
      hash = "sha256-mMJ6PAbhjESXBF8tTezOLHFu8RyyFc9bJ7vqbuCHcRU=";
    };
}
