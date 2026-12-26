{ opensnitch-ebpf, writeShellScript }:
let
  attempt = opensnitch-ebpf.overrideAttrs {
    buildPhase = ''
      if make >log 2>&1; then
        echo 1 >status
      elif grep -q "Target-incompatible DataLayout" log; then
        echo 0 >status
      else
        cat log
        exit 1
      fi
    '';
    installPhase = "cp status $out";
    postFixup = "";
  };
in
writeShellScript "opensnitch-ebpf-llvm22-probe" ''
  exit "$(<${attempt})"
''
