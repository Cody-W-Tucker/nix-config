let
  pname = "langfuse";
  version = "4.15.2";
  hash = "sha256-f4GPOMwi2rqI/c7GLSrdzuThjRr0Upl4ttB1AehraUY=";
in
{
  inherit pname version hash;
  src = fetchPypi: fetchPypi { inherit pname version hash; };
}
