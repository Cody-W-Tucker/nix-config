{ src, vimUtils }:

vimUtils.buildVimPlugin {
  pname = "99";
  version = "unstable-${src.shortRev}";
  inherit src;

  nvimRequireCheck = "99";
}
