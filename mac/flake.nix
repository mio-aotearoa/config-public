{
  description = "Mio's darwin configuration";

  inputs = {
    #multiverse.url = "github:fzakaria/nixpkgs-multiverse";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
    };
    flake-utils.url = "github:numtide/flake-utils";
    # https://github.com/NixOS/nixpkgs/pull/449689
    #nixpkgs-staging.url = "github:NixOS/nixpkgs/staging";
    #nixpkgs-new.url = "github:NixOS/nixpkgs/master";
    #nixpkgs-stable.url = "https://nixos.org/channels/nixpkgs-26.05-darwin/nixexprs.tar.xz"; # for /etc/nix/registry.json
    #nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nixpkgs-unstable.url = "https://nixos.org/channels/nixpkgs-unstable/nixexprs.tar.zst";
    #nixpkgs-unstable.url = "github:NixOS/nixpkgs/767b0d3ec98a143ad9ed7dfc0d5553510ac27133"; # https://hydra.nixos.org/job/nixpkgs/unstable/unstable#tabs-constituents
    nixpkgs.follows = "nixpkgs-unstable";
    #nixpkgs.url = "github:NixOS/nixpkgs/master";
    #nixpkgs-pin4.url = "https://releases.nixos.org/nixpkgs/nixpkgs-26.11pre1084597.73e728ddb6b7/nixexprs.tar.zst"; # a commit from nixpkgs-unstable # has the nix that has less sandbox problems - pkgs-pin4.nix
    #nixpkgs-pin5.url = "https://releases.nixos.org/nixpkgs/nixpkgs-26.11pre1105041.885ba4d038f1/nixexprs.tar.zst"; # a commit from nixpkgs-unstable
    #nixpkgs-pin6.url = "https://releases.nixos.org/nixpkgs/nixpkgs-26.11pre1051111.d482ef84049d/nixexprs.tar.zst"; # a commit from nixpkgs-unstable
    #nixpkgs-pin7.url = "https://releases.nixos.org/nixpkgs/nixpkgs-26.11pre1104102.e62746b0b472/nixexprs.tar.zst"; # a commit from nixpkgs-unstable
    nixpkgs-pin8.url = "https://releases.nixos.org/nixpkgs/nixpkgs-27.05pre1140914.5845f98838c9/nixexprs.tar.zst"; # a commit from nixpkgs-unstable
    nixpkgs-pin9.url = "https://releases.nixos.org/nixpkgs/nixpkgs-27.05pre1138872.9215894a320d/nixexprs.tar.zst"; # a commit from nixpkgs-unstable
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #pinix = {
    #  url = "git+https://github.com/remi-dupre/pinix.git";
    #  inputs.nixpkgs.follows = "nixpkgs";
    #};
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #  --option 'extra-substituters' 'https://chaotic-nyx.cachix.org/' --option extra-trusted-public-keys "chaotic-nyx.cachix.org-1:HfnXSw4pj95iI/n17rIDy40agHj12WfF+Gqk6SonIT8="
    chaotic = {
      #url = "github:lonerOrz/nyx-loner";
      url = "github:chaotic-cx/nyx";
      #inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    nur = {
      #url = "github:mio-aotearoa/NUR";
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };
    darwin-emacs = {
      # pin to avoid frequent updates and building emacs
      url = "github:nix-giant/nix-darwin-emacs/4cb54131e6782fb5f7f123907de3ada5b5eadde3";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
    #emacs-overlay = {
    #  url = "github:nix-community/emacs-overlay";
    #  inputs.nixpkgs.follows = "nixpkgs";
    #  inputs.nixpkgs-stable.follows = "nixpkgs-stable";
    #};
    mac-app-util = {
      url = "github:hraban/mac-app-util/c89e887849ea84a2edb6891d430677a85e8465d4";
      inputs.nixpkgs.follows = "nixpkgs";
      #inputs.nixpkgs.follows = "nixpkgs-pin9";
      #inputs.nixpkgs.url = "github:NixOS/nixpkgs/b579d443b37c9c5373044201ea77604e37e748c8"; # a commit from nixpkgs-unstable
      inputs.flake-utils.follows = "flake-utils";
      inputs.cl-nix-lite.inputs.flake-parts.follows = "flake-parts";
      inputs.treefmt-nix.inputs.nixpkgs.follows = "mac-app-util/nixpkgs";
      inputs.cl-nix-lite.inputs.nixpkgs.follows = "mac-app-util/nixpkgs";
      inputs.cl-nix-lite.inputs.treefmt-nix.follows = "mac-app-util/treefmt-nix";
    };
    #  --option 'extra-substituters' 'https://cache.numtide.com' --option extra-trusted-public-keys "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      #inputs.nixpkgs.follows = "nixpkgs"; # no overide to have binary cache.
      inputs.blueprint.inputs.systems.follows = "flake-utils/systems";
      inputs.flake-parts.follows = "flake-parts";
    };
    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";
    #stylix = {
    #  url = "github:nix-community/stylix";
    #  inputs.nixpkgs.follows = "nixpkgs";
    #};
    #nix-rosetta-builder = {
    #  url = "github:cpick/nix-rosetta-builder";
    #  inputs.nixpkgs.follows = "nixpkgs";
    #};
    mio = {
      url = "git+https://github.com/mio-aotearoa/nurpkgs.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # pin to avoid rebuild
    mio-betterbird.url = "github:mio-aotearoa/nurpkgs/d6916c268f612d7fd307cac60da74fe99bed52b1";
    deploy-rs = {
      url = "github:serokell/deploy-rs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    selector4nix = {
      url = "github:StarryReverie/selector4nix";
      #inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };
    exo = {
      url = "github:mio-aotearoa/exo";
      #inputs.nixpkgs.follows = "nixpkgs";
    };
    import-tree.url = "github:denful/import-tree";
    den.url = "github:denful/den";
    apple-fonts = {
      url = "github:Lyndeno/apple-fonts.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    chinese-fonts-overlay = {
      url = "github:brsvh/chinese-fonts-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-tarmac = {
      url = "github:Mic92/nix-tarmac";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    iets = {
      url = "github:numtide/iets";
    };
  };

  outputs =
    inputs0@{ self, flake-parts, ... }:
    flake-parts.lib.mkFlake { inputs = inputs0; } (
      { withSystem, ... }: {
        systems = [
          "x86_64-darwin"
          "aarch64-darwin"
        ];
        imports = [
          inputs0.den.flakeModule
        ];
        perSystem =
          {
            system,
            pkgs,
            config,
            lib,
            ...
          }:
          let
            pkgs0 = import inputs0.nixpkgs {
              inherit system;
              config.allowDeprecatedx86_64Darwin = "force";
            };
            nixpkgs-drv = pkgs0.applyPatches {
              name = "nixpkgs-patched";
              src = inputs0.nixpkgs.outPath;
              patches =
                with pkgs0;
                (callPackage ../patches.nix { })
                ++ [
                  # possible to consider patches
                  # supertuxkart: updates for darwin and app experience - https://github.com/NixOS/nixpkgs/pull/520901.diff
                  # gimp3: fix Darwin build - https://github.com/NixOS/nixpkgs/pull/513484.diff
                  # lib.options: several small performance cleanups - https://github.com/NixOS/nixpkgs/pull/517802.diff
                  # 64gram: fix darwin build with Qt 6.11 - https://github.com/NixOS/nixpkgs/pull/520733.diff
                  # keepassxc: fix pcsc for darwin - https://github.com/NixOS/nixpkgs/pull/520328.diff
                  # remmina: fix missing sidebar icons on macOS - https://github.com/NixOS/nixpkgs/pull/514651.patch
                ];
            };
            nixpkgs =
              (import "${nixpkgs-drv}/flake.nix").outputs {
                self = nixpkgs;
              }
              // {
                inherit (nixpkgs-drv) outPath;
                _type = "flake";
              };
            iets-drv = pkgs0.applyPatches {
              name = "iets-patched";
              src = inputs0.iets.outPath;
              patches = pkgs0.callPackage ../iets-patches.nix { };
            };
            iets =
              (import "${iets-drv}/flake.nix").outputs (
                inputs0.iets.inputs
                // {
                  inherit nixpkgs;
                  self = iets;
                }
              )
              // {
                inherit (iets-drv) outPath;
                _type = "flake";
              };
          in
          {
            _module.args.pkgs = import nixpkgs {
              inherit system;
              config.allowDeprecatedx86_64Darwin = "force";
            };
            packages.nixpkgs-patched = nixpkgs;
            packages.iets-patched = iets;
          };

        flake =
          let
            the = (
              system:
              withSystem system (
                { config, pkgs, ... }:
                let
                  nixpkgs = config.packages.nixpkgs-patched;
                  iets = config.packages.iets-patched;
                  inputs-patched =
                    builtins.mapAttrs
                      (
                        name: input:
                        if input ? inputs && input.inputs ? nixpkgs && input.inputs.nixpkgs == inputs0.nixpkgs then
                          let
                            inputs' = input.inputs // {
                              inherit nixpkgs;
                              self = patched-input;
                            };
                            patched-input = (import "${input.outPath}/flake.nix").outputs inputs' // {
                              outPath = input.outPath;
                              inputs = inputs';
                              inherit (input) sourceInfo;
                              _type = "flake";
                            };
                          in
                          patched-input
                        else
                          input
                      )
                      (
                        inputs0
                        // {
                          inherit iets;
                        }
                      );
                  inherit (inputs-patched) darwin deploy-rs mio;

                  pkgs = import nixpkgs {
                    inherit system;
                    config.allowDeprecatedx86_64Darwin = "force";
                  };
                  # nixpkgs with deploy-rs overlay but force the nixpkgs package
                  deployPkgs = import nixpkgs {
                    inherit system;
                    config.allowDeprecatedx86_64Darwin = "force";
                    overlays = [
                      deploy-rs.overlays.default
                      (self: super: {
                        deploy-rs = {
                          inherit (pkgs) deploy-rs;
                          lib = super.deploy-rs.lib;
                        };
                      })
                    ];
                  };
                in
                {
                  inputs = inputs-patched // {
                    inherit nixpkgs;
                    nixpkgs-unpatched = inputs0.nixpkgs;
                    nixpkgs-patched = nixpkgs;
                  };
                  inherit
                    darwin
                    deployPkgs
                    deploy-rs
                    system
                    ;
                  inherit (inputs0) self;
                }
              )
            );
          in
          {
            # DETAILS REMOVED
            darwinConfigurations."NixMac" =
              with the "aarch64-darwin";
              let
                den = import ../den-config.nix { inherit inputs system; };
                inherit (den.hosts.aarch64-darwin) NixMac;
              in
              darwin.lib.darwinSystem {
                specialArgs = {
                  inherit inputs system;
                };
                modules = [
                  NixMac.mainModule
                  #./builder-uninstall.nix
                  #./builder-firstinstall.nix
                ];
              };
            darwinConfigurations.NixMac-2 = self.darwinConfigurations."NixMac";
          };
      }
    );
}
