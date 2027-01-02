{
  description = "CodyOS";
  inputs = {
    laya-nix = {
      url = "github:Cody-W-Tucker/laya-nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    nixpkgs.url = "https://channels.nixos.org/nixos-26.11/nixexprs.tar.zst";
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-secrets.url = "github:Cody-W-Tucker/nixos-secrets";
    vpn-confinement.url = "github:Maroka-chan/VPN-Confinement";

    nixpkgs-unstable.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    home-manager-stable = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    stylix = {
      url = "github:danth/stylix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    nixvim-stable = {
      url = "github:nix-community/nixvim/nixos-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
      inputs.home-manager.follows = "home-manager";
    };
    nextmeeting = {
      url = "github:Cody-W-Tucker/nextmeeting-nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    # nixperf: ignore[PERF078]
    llm-agents.url = "github:numtide/llm-agents.nix";
    hex = {
      url = "github:anomalyco/hex";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
      inputs.home-manager.follows = "home-manager";
    };
    ai-usagebar = {
      url = "github:akitaonrails/ai-usagebar";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    googleworkspace-cli = {
      url = "github:googleworkspace/cli";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    # nixperf: ignore[PERF078]
    cognitive-assistant = {
      url = "github:Cody-W-Tucker/Cognitive-Assistant";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        kiwari.follows = "kiwari";
      };
    };
    # nixperf: ignore[PERF078]
    prompts = {
      url = "github:Cody-W-Tucker/prompts";
      inputs = {
        library.follows = "cognitive-assistant";
        kiwari.follows = "kiwari";
      };
    };
    miniflux-curator = {
      url = "github:Cody-W-Tucker/miniflux-curator";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    hermes-agent = {
      url = "github:NousResearch/hermes-agent";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
      inputs.home-manager.follows = "home-manager";
    };
    claude-observability-plugin = {
      url = "github:langfuse/claude-observability-plugin";
      flake = false;
    };
    hermes-agenda = {
      url = "github:zzzubair/hermes-agenda";
      flake = false;
    };
    # nixperf: ignore[PERF078]
    horae.url = "github:numtide/horae";
    neovim-99 = {
      url = "github:ThePrimeagen/99";
      flake = false;
    };
    whatchanged-yazi = {
      url = "github:WhoSowSee/whatchanged.yazi";
      flake = false;
    };
    yazi-plugins = {
      url = "github:ShikherVerma/yazi-plugins";
      flake = false;
    };
    nib = {
      url = "github:manic-systems/nib";
      inputs = {
        nixpkgs.follows = "nixpkgs-unstable";
        fenix.follows = "";
      };
    };
    den.url = "github:denful/den/latest";
    import-tree.url = "github:vic/import-tree";
    stevenblack = {
      url = "github:StevenBlack/hosts";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    # nixperf: ignore[PERF078]
    kiwari = {
      url = "github:Cody-W-Tucker/kiwari";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        llm-agents.follows = "llm-agents";
        nib.follows = "nib";
      };
    };
    kintsugi = {
      url = "github:Cody-W-Tucker/kintsugi";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        kiwari.follows = "";
      };
    };
    # nixperf: ignore[PERF078]
    kata = {
      url = "github:Cody-W-Tucker/kata";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        kiwari.follows = "kiwari";
      };
    };
  };

  outputs =
    inputs:
    removeAttrs
      (inputs.nixpkgs.lib.evalModules {
        modules = [
          inputs.den.flakeModule
          (inputs.import-tree ./modules)
        ];
        specialArgs = { inherit inputs; };
      }).config.flake
      [ "denful" ];
}
