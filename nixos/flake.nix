{
  inputs = {
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    #multiverse.url = "github:fzakaria/nixpkgs-multiverse";
    flake-compat.url = "github:NixOS/flake-compat";
    # --option extra-substituters https://niri.cachix.org --option extra-trusted-public-keys niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964=
    #niri.url = "github:sodiboo/niri-flake";
    # --option extra-substituters https://install.determinate.systems --option extra-trusted-public-keys cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM=
    #determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/*"; # https://docs.determinate.systems/guides/advanced-installation#nixos
    #nixpkgs-2511.url = "github:NixOS/nixpkgs/nixos-25.11";
    #nixpkgs-2511.url = "github:NixOS/nixpkgs/release-25.11";
    #nixpkgs-2505.url = "github:NixOS/nixpkgs/release-25.05";
    #nixpkgs-small.url = "github:NixOS/nixpkgs/nixos-unstable-small";
    #nixpkgs-small.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    #nixpkgs-small.url = "github:NixOS/nixpkgs/6cdc7fc76e8bf7fde9fa43a849fcaaa70e230dee"; # a commit from nixpkgs-unstable
    nixpkgs-stable.url = "https://nixos.org/channels/nixos-26.11/nixexprs.tar.xz";
    nixpkgs-unstable.url = "https://nixos.org/channels/nixos-unstable/nixexprs.tar.zst";
    #nixpkgs-unstable.url = "github:NixOS/nixpkgs/0bb7ec54c8483066ec9d7720e780a5caa71f8612"; # https://hydra.nixos.org/job/nixos/unstable/tested#tabs-constituents
    nixpkgs.follows = "nixpkgs-unstable";
    #nixpkgs-pin.url = "https://releases.nixos.org/nixos/unstable/nixos-26.11pre1093333.fe13242281a6/nixexprs.tar.zst"; # a commit from nixos-unstable
    nixpkgs-pin2.url = "https://releases.nixos.org/nixos/unstable/nixos-27.05pre1151249.cdaea047fcab/nixexprs.tar.zst"; # a commit from nixos-unstable
    #nixpkgs-pin3.url = "https://releases.nixos.org/nixos/unstable/nixos-26.11pre1129576.58d0d3e9d527/nixexprs.tar.zst"; # a commit from nixos-unstable
    #nixpkgs-pin4.url = "https://releases.nixos.org/nixos/unstable/nixos-26.11pre1125864.2786a2a72088/nixexprs.tar.zst"; # a commit from nixos-unstable-small
    #nixpkgs-new.url = "github:NixOS/nixpkgs/master";
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko.url = "git+https://github.com/nix-community/disko.git?shallow=1";
    disko.inputs.nixpkgs.follows = "nixpkgs";
    impermanence = {
      url = "git+https://github.com/nix-community/impermanence.git?shallow=1";
      inputs.home-manager.follows = "home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "git+https://github.com/nix-community/home-manager.git?shallow=1&ref=master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    /*
      home-manager-2511 = {
        url = "git+https://github.com/nix-community/home-manager.git?shallow=1&ref=release-25.11";
        inputs.nixpkgs.follows = "nixpkgs-2511";
      };
    */
    home-manager-7074 = {
      # based on https://github.com/nix-community/home-manager/pull/7074
      # default set to copy, so homemanager inside WSL can kind of manage windows home files!
      # known problem: a lot of hm-backup-* files created
      url = "git+https://github.com/mio-aotearoa/home-manager.git?shallow=1&ref=file-mode";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    rust-overlay = {
      url = "git+https://github.com/oxalica/rust-overlay.git?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    #jovian.follows = "chaotic/jovian";
    /*
      jovian = {
        url = "github:Jovian-Experiments/Jovian-NixOS";
        #url = "git+https://github.com/Jovian-Experiments/Jovian-NixOS.git?shallow=1";
        inputs.nixpkgs.follows = "nixpkgs";
      };
    */
    chaotic = {
      url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
      #url = "github:chaotic-cx/nyx/67359755c42ac613e66fde6678ae38dfbaada062";
      #inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    /*
      chaotic_pin = {
        url = "github:chaotic-cx/nyx/205e298182afe92f1df9a6192a5341cd3eae9dd1";
        #inputs.nixpkgs.follows = "nixpkgs";
        inputs.home-manager.follows = "home-manager";
      };
    */
    /*
      chaotic-ff-nightly = {
        #url = "github:lonerOrz/nyx-loner";
        url = "github:chaotic-cx/nyx/01550f84c0af977a55bb4b14623de93a4be8fe0f";
        #inputs.nixpkgs.follows = "nixpkgs";
        inputs.home-manager.follows = "home-manager";
      };
    */
    #chaotic.url = "git+https://github.com/mio-aotearoa/nyx-loner.git";
    systems.url = "github:nix-systems/triplet";
    flake-utils = {
      url = "github:numtide/flake-utils";
      inputs.systems.follows = "systems";
    };
    rust-fp = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:ChocolateLoverRaj/rust-fp/2d0b547e8800eea66d06fb52ed946f52cab30e37";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.rust-overlay.follows = "rust-overlay";
      inputs.flake-utils.follows = "flake-utils";
    };
    /*
      musnix = {
        url = "git+https://github.com/musnix/musnix.git";
        inputs.nixpkgs.follows = "nixpkgs";
      };
    */
    # pin niche inputs to avoid bad people taking over.
    nix-flatpak.url = "github:gmodena/nix-flatpak/02656785ab214fa1c9655f1beaaf0269eeeec2ca";
    /*
      lix-module = {
        #url = "https://git.lix.systems/lix-project/nixos-module/archive/release-2.93.tar.gz";
        url = "https://git.lix.systems/lix-project/nixos-module/archive/main.tar.gz";
        inputs.nixpkgs.follows = "nixpkgs";
        inputs.flake-utils.follows = "flake-utils";
      };
    */
    grub2-themes = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:vinceliuice/grub2-themes/4c5a77125b93f833edc9bf7b14a899faa8ac79c6";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware = {
      url = "git+https://github.com/NixOS/nixos-hardware.git?shallow=1&ref=master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    plasma-manager = {
      url = "git+https://github.com/nix-community/plasma-manager.git?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    vscode-server = {
      url = "github:nix-community/nixos-vscode-server";
      inputs.flake-parts.follows = "flake-parts";
    };
    nixos-wsl = {
      url = "git+https://github.com/nix-community/NixOS-WSL.git?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-compat.follows = "flake-compat";
    };
    nix-on-droid = {
      url = "github:nix-community/nix-on-droid/master";
      # https://github.com/nix-community/nix-on-droid/pull/523
      #url = "github:petm5/nix-on-droid/aede3d553095e22404bf4966d4faf865f32614db";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nixpkgs-docs.follows = "nix-on-droid/nixpkgs";
      inputs.nixpkgs-for-bootstrap.follows = "nix-on-droid/nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";
    #stylix = {
    #  url = "github:nix-community/stylix";
    #  inputs.nixpkgs.follows = "nixpkgs";
    #};
    rosetta-spice = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:zhaofengli/rosetta-spice/fefbca8a554290e54311c1d5cf7354f318ff1c16";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
      inputs.flake-compat.follows = "flake-compat";
    };
    # --option extra-substituters https://nixos-apple-silicon.cachix.org --option extra-trusted-public-keys nixos-apple-silicon.cachix.org-1:8psDu5SA5dAD7qA0zMy5UT292TxeEPzIz8VVEr2Js20=
    nixos-apple-silicon = {
      url = "github:nix-community/nixos-apple-silicon";
      inputs.nixpkgs.follows = "nixpkgs"; # needs to comment out this to use binary cache
      inputs.flake-compat.follows = "flake-compat";
    };
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    nur = {
      #url = "github:nix-community/NUR";
      url = "git+https://github.com/nix-community/NUR.git?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };
    #emacs-overlay = {
    #  url = "github:nix-community/emacs-overlay";
    #  inputs.nixpkgs.follows = "nixpkgs";
    #  inputs.nixpkgs-stable.follows = "nixpkgs-stable";
    #};
    razerdaemon = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:JosuGZ/razer-laptop-control/2c224ef0cda712f826056450d89e12c5f7bf3d0d";
      #url = "git+https://github.com/mio-aotearoa/razer-laptop-control.git?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
    stable-diffusion-webui-nix = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:Janrupf/stable-diffusion-webui-nix/034b3e961f9c22a62e97b8c7f5d4698b318c23f8";
      #url = "github:mio-aotearoa/stable-diffusion-webui-nix/patch-1";
      #inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
    nixified-ai = {
      url = "github:nixified-ai/flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.hercules-ci-effects.follows = "hercules-ci-effects";
    };
    hercules-ci-effects = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:hercules-ci/hercules-ci-effects/9eecf40bc88648c7b5474b476a7b325fa78b5606";
      inputs.flake-parts.follows = "flake-parts";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    mio = {
      url = "github:mio-aotearoa/nurpkgs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    mac-style-plymouth = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:SergioRibera/s4rchiso-plymouth-theme/2f782f4b68ce1c00cef3fde6970d7b4241bb97d4";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
    mac-style-plymouth-b = {
      #url = "github:SergioRibera/s4rchiso-plymouth-theme";
      url = "github:mio-aotearoa/s4rchiso-plymouth-theme/b";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.follows = "flake-utils";
    };
    vicinae = {
      url = "github:vicinaehq/vicinae";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
    };
    vicinae-extensions = {
      url = "github:vicinaehq/extensions";
      inputs.vicinae.follows = "vicinae";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
    };
    #ucodenix.url = "github:e-tho/ucodenix";
    #noctalia = {
    #  url = "github:noctalia-dev/noctalia-shell";
    #  inputs.nixpkgs.follows = "nixpkgs";
    #};
    steam-config-nix = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:different-name/steam-config-nix/64ed84993738d84cf10dfe6011bc85177414ac2d";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.systems.follows = "systems";
    };
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      #need binary cache#inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
      inputs.flake-parts.follows = "flake-parts";
    };
    nix-snapd = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:nix-community/nix-snapd";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.flake-compat.follows = "flake-compat";
    };
    nix-bwrapper = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:Naxdy/nix-bwrapper/6c36ea5c9f3a0088efd05d93194515a3ee665883";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.treefmt-nix.follows = "treefmt-nix";
      #inputs.treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";
      #inputs.nuschtosSearch.inputs.nixpkgs.follows = "nixpkgs";
      #inputs.nuschtosSearch.inputs.flake-utils.follows = "flake-utils";
    };
    nixpak = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:nixpak/nixpak/3b061c82f9ccb99973154ffced2391535da7b66b";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.hercules-ci-effects.follows = "hercules-ci-effects";
    };
    # --option extra-substituters https://nix-gaming.cachix.org --option extra-trusted-public-keys nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4=
    nix-gaming = {
      url = "github:fufexan/nix-gaming";
      #need binary cache#inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      #inputs.git-hooks.inputs.flake-compat.follows = "flake-compat";
      inputs.flake-compat.follows = "flake-compat";
    };
    # pin niche inputs to avoid bad people taking over.
    pkgs-by-name-for-flake-parts.url = "github:drupol/pkgs-by-name-for-flake-parts/7ba1cd4a9a72c9c6c272018a63f090f2c912a171";
    nix-webapps = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:TLATER/nix-webapps/1bb9ee8e3f428575c1c6898ae7af8d96416d696a";
      inputs.flake-parts.follows = "flake-parts";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
      inputs.pkgs-by-name-for-flake-parts.follows = "pkgs-by-name-for-flake-parts";
    };
    /*
      # https://github.com/mwlaboratories/phoneputer/blob/13070a74737bd184f4814c056571862f80036c5b/flake.nix#L11
      # Mobile-NixOS repository - provides mobile-specific modules and device support
      mobile-nixos = {
        url = "github:mobile-nixos/mobile-nixos";
        flake = false; # We import it directly, not as a flake
      };
    */
    nixos-avf = {
      #url = "github:nix-community/nixos-avf";
      # https://github.com/nix-community/nixos-avf/pull/45
      url = "github:nix-community/nixos-avf/4c557dc7444eb6b6b16937e9e788cbd20496748a";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    repo = {
      url = "github:mio-aotearoa/repo";
      inputs.flake-parts.follows = "flake-parts";
      inputs.flake-utils.follows = "flake-utils";
      inputs.flake-compat.follows = "flake-compat";
      inputs.treefmt-nix.follows = "treefmt-nix";
      #inputs.android-nixpkgs.inputs.flake-utils.follows = "flake-utils";
      inputs.nixos-apple-silicon.follows = "nixos-apple-silicon";
    };
    selector4nix = {
      url = "github:StarryReverie/selector4nix";
      #inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };
    nix-mineral = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:cynicsketch/nix-mineral/4805cb37d5cbf588f1328e1889b06d89da391ae9";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-compat.follows = "flake-compat";
      inputs.flake-parts.follows = "flake-parts";
      inputs.ndg.inputs.nixpkgs.follows = "nixpkgs";
    };
    deploy-rs = {
      url = "github:serokell/deploy-rs";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.utils.follows = "flake-utils";
    };
    /*
      globalprotect-openconnect = {
        # pin niche inputs to avoid bad people taking over.
        url = "github:yuezk/GlobalProtect-openconnect/fe55d11fc49bf30341ddc3ac8784b7f49be3ae9c";
        inputs.flake-utils.follows = "flake-utils";
        inputs.nixpkgs.follows = "nixpkgs";
        inputs.naersk.inputs.nixpkgs.follows = "nixpkgs";
      };
    */
    import-tree.url = "github:denful/import-tree";
    den.url = "github:denful/den";
    # pin to avoid rebuild
    mio-betterbird.url = "github:mio-aotearoa/nurpkgs/d6916c268f612d7fd307cac60da74fe99bed52b1";
    chinese-fonts-overlay = {
      url = "github:brsvh/chinese-fonts-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    apple-fonts = {
      url = "github:Lyndeno/apple-fonts.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    /*
      nixpak-apps = {
        url = "github:Murkiness4095/nix-packages";
        #inputs.nixpkgs.follows = "nixpkgs";
        inputs.nixpkgs.url = "https://releases.nixos.org/nixos/unstable/nixos-27.05pre1143916.23bf3288d87f/nixexprs.tar.zst";
        inputs.nixpak.follows = "nixpak";
        inputs.treefmt-nix.follows = "treefmt-nix";
        inputs.flake-parts.follows = "flake-parts";
        inputs.denial.inputs.nixpkgs.follows = "nixpkgs-stable";
        inputs.denial.inputs.nixpkgsUnstable.follows = "nixpkgs-unstable";
        inputs.pre-commit-hooks.inputs.flake-compat.follows = "flake-compat";
      };
    */
    ryan4yin = {
      url = "github:ryan4yin/nix-config";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nixpkgs-stable.follows = "nixpkgs-stable";
      inputs.home-manager.follows = "home-manager";
      inputs.disko.follows = "disko";
      inputs.nixpak.follows = "nixpak";
      inputs.llm-agents.follows = "llm-agents";
    };
    nix-framework-fingerprint-led-blink = {
      # pin niche inputs to avoid bad people taking over.
      url = "github:sophronesis/nix-framework-fingerprint-led-blink/bc3aabfcebdbf774734fdef83b59794b77dbaad8";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-tarmac = {
      url = "github:Mic92/nix-tarmac";
      inputs.nixpkgs.follows = "nixpkgs";
      #inputs.nixpkgs.url = "https://releases.nixos.org/nixos/unstable/nixos-27.05pre1143916.23bf3288d87f/nixexprs.tar.zst";
    };
    iets = {
      url = "github:numtide/iets";
    };
  };

  outputs =
    inputs@{
      nix-on-droid,
      ...
    }:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      imports = [ ./nixos.nix ];
      perSystem =
        { pkgs, ... }:
        let
          inherit (pkgs) applyPatches callPackage fetchpatch;
          nixpkgs-drv = applyPatches {
            name = "nixpkgs-patched";
            src = inputs.nixpkgs;
            # PR .patch URLs track branch head, so the hash changes when the PR is updated.
            # That is intentional: a hash mismatch surfaces PR updates at rebuild time.
            patches = (callPackage ../patches.nix { }) ++ [
              # to consider:
              # maven: provide default plugins per Maven version to buildMavenPackage https://github.com/NixOS/nixpkgs/pull/527061
              /*
                (fetchpatch {
                  name = "local-ai: 2.28.0 -> 4.x";
                  url = "https://github.com/NixOS/nixpkgs/pull/480216.diff";
                  hash = "sha256-kAzQNvxbAsYGKZ+NUTQPsPqtjFxVdIbj1us+Znt+7EU=";
                })
              */
              /*
                (fetchpatch {
                  name = "nixos/firefox: make variant librewolf";
                  url = "https://github.com/NixOS/nixpkgs/pull/467398.diff";
                  hash = "sha256-qkUXGG0GEe0vC1/0J/DUAPPM9Oj71vRZ24sKmmLtYAQ=";
                })
              */
              # conflicts. https://github.com/NixOS/nixpkgs/pull/525012 nixos/hardware/printers: make ensure-printers partOf cups
              /*
                (fetchpatch {
                  name = "systemd-boot: add options for entry naming and date format";
                  url = "https://github.com/NixOS/nixpkgs/pull/516959.diff";
                  hash = "sha256-cpe1V1wm9jWk/D8vNlXeOHdBlxptmte2gUX3YjyLczE=";
                })
              */
              (fetchpatch {
                name = "nixos/antigravity: init module";
                url = "https://github.com/NixOS/nixpkgs/pull/510915.diff";
                hash = "sha256-rXSixbD+aiCcnwqSNCSeIgtkY0o5M7sWlorL8GXCuws=";
              })
              /*
                # conflicts
                (fetchpatch {
                  name = "nixos/wireless: add support for setting wireless regdom";
                  url = "https://github.com/NixOS/nixpkgs/pull/528908.patch";
                  hash = "sha256-C/NMN+/l6W01HKOBib9RJiJt7+0AvIVlmNWXwC/oKAk=";
                })
              */
              /*
                (fetchpatch {
                  name = "nixos/systemd-boot: defer boot file garbage collection";
                  url = "https://github.com/NixOS/nixpkgs/pull/531008.diff";
                  hash = "sha256-H4NMS9eDsJ1zM6gLQdZtyyBYumjKArrCFDcWeE+IOJQ=";
                })
              */
              /*
                (fetchpatch {
                  name = "nixos/btrfs: add services.btrfs.autoReclaim option";
                  url = "https://github.com/NixOS/nixpkgs/pull/527555.patch";
                  hash = "sha256-QAnG7lVV3zwpHyraSwGVOKK62gxGvECvKSXSKpdpw5w=";
                })
              */
              # https://github.com/NixOS/nixpkgs/issues/442117
              (fetchpatch {
                name = "Add deny fprintd PAM auth for su/sudo without tty";
                url = "https://github.com/joshperry/nixpkgs/commit/e256ef2283759082941ddb6dd422b7d885378db4.patch";
                hash = "sha256-WeKRwcAvQNhcRAjLtjX+kYX8Mp59TYBjrTQqh7znEkU=";
              })
              /*
                # unsure
                (fetchpatch {
                  name = "lib.options: several small performance cleanups";
                  url = "https://github.com/NixOS/nixpkgs/pull/517802.diff";
                  hash = "sha256-sVrOQJdfTz4ar5aNZDEAIWY+fHj0BI+U2yuOzBigBAA=";
                })
                (fetchpatch {
                  name = "lib.modules: small optimizations";
                  url = "https://github.com/NixOS/nixpkgs/pull/517881.diff";
                  hash = "sha256-PQoIfuw+GjtN8nHqc/vUEpbrIS+3IUxkxHzx2Ctjolw=";
                })
              */
              /*
                # unsure
                (fetchpatch {
                  name = "linuxPackages.ntfs: init at 0-unstable-2026-05-03, nixos/ntfs: add option to use new NTFS(NTFSPLUS) module";
                  url = "https://github.com/NixOS/nixpkgs/pull/519075.patch";
                  hash = "sha256-E6ZRUd3nXN6AxNzUt1MC3jE1AVL7py/tnLUkd7UgN+o=";
                })
              */
            ];
          };
          nixpkgs =
            (import "${nixpkgs-drv}/flake.nix").outputs {
              self = nixpkgs;
            }
            // {
              inherit (nixpkgs-drv) outPath;
              # for https://github.com/hercules-ci/flake-parts/blob/f7c1a2d347e4c52d5fb8d10cb4d94b5884e546fb/modules/perSystem.nix#L113
              _type = "flake";
            };
          iets-drv = pkgs.applyPatches {
            name = "iets-patched";
            src = inputs.iets.outPath;
            patches = pkgs.callPackage ../iets-patches.nix { };
          };
          iets =
            (import "${iets-drv}/flake.nix").outputs (
              inputs.iets.inputs
              // {
                inherit nixpkgs;
                self = iets;
              }
            )
            // {
              inherit (iets-drv) outPath;
              _type = "flake";
            };
          nixos-avf-drv = applyPatches {
            name = "nixos-avf-patched";
            src = inputs.nixos-avf;
            patches = [
              (fetchpatch {
                name = "Get rid of deprecation warnings on nixos-unstable";
                url = "https://github.com/nix-community/nixos-avf/pull/39.patch";
                hash = "sha256-PGd0Bk+tgkXXWAcUyJg7f+XREvMo84/tdGWk2auAgM0=";
              })
            ];
          };
          nixos-avf =
            (import "${nixos-avf-drv}/flake.nix").outputs {
              self = nixos-avf;
              nixpkgs = nixpkgs;
            }
            // {
              outPath = toString nixos-avf-drv;
            };
          inputs1 = inputs // {
            nixpkgs-unpatched = inputs.nixpkgs;
            nixpkgs-patched = nixpkgs;
            inherit nixpkgs nixos-avf iets;
          };
          inputs-patched = builtins.mapAttrs (
            name: input:
            if input ? inputs && input.inputs ? nixpkgs && input.inputs.nixpkgs == inputs.nixpkgs then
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
          ) inputs1;
        in
        {
          _module.args.inputs-patched = inputs-patched;
        };
      flake = rec {
        /*
          # https://gist.github.com/FlakM/0535b8aa7efec56906c5ab5e32580adf?permalink_comment_id=5167381#gistcomment-5167381
          apps = {
            x86_64-linux = {
              vm-ego = {
                type = "app";
                program = "${vms.ego}/bin/run-nixos-vm";
              };
            };
          };
          # https://gist.github.com/FlakM/0535b8aa7efec56906c5ab5e32580adf?permalink_comment_id=5148581#gistcomment-5148581
          vms.ego = nixosConfigurations.vm-ego.config.system.build.vm;
          nixosConfigurations.vm-ego =
            let
              nixpkgs = inputs.nixpkgs-2511;
            in
            nixpkgs.lib.nixosSystem rec {
              system = "x86_64-linux";
              specialArgs = {
                inherit inputs system nixpkgs;
              };
              modules = [
                ./vm-ego
              ];
            };
        */
        # nix-on-droid switch --flake ~/config/nixos
        nixOnDroidConfigurations.default = nix-on-droid.lib.nixOnDroidConfiguration {
          modules = [
            ./nix-on-droid.nix
          ];
          extraSpecialArgs = {
            inherit inputs;
            system = "aarch64-linux";
          };
          # https://github.com/nix-community/nix-on-droid/issues/495
          pkgs = import inputs.nixpkgs {
            system = "aarch64-linux";
            overlays = [
              nix-on-droid.overlays.default
              inputs.nur.overlays.default
              #(final: prev: { lix = prev.lixPackageSets.latest.lix; })
              #lix-module.overlays.lixFromNixpkgs
            ];
          };
          home-manager-path = inputs.home-manager.outPath;
        };
      };
    };
}
