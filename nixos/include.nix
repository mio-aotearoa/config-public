{
  config,
  inputs,
  lib,
  pkgs,
  osConfig ? config,
  ...
}@args:
let
  upper = (import ../include.nix args);
  this =
    upper
    // (with upper; rec {
      countryCode = "NZ";
      inherit (pkgs) fetchpatch;
      mkNixPak = inputs.nixpak.lib.nixpak {
        inherit (pkgs) lib;
        inherit pkgs;
      };
      mioPak =
        config:
        if boot-to-steam then
          (config { sloth = lib.throw "no sloth"; }).app.package
        else
          (mkNixPak {
            config =
              args1@{ sloth, ... }:
              let
                prev = config args1;
                _bubblewrap = prev.bubblewrap or { };
                _bind = _bubblewrap.bind or { };
                _dev = _bind.dev or [ ];
              in
              prev
              // {
                bubblewrap = _bubblewrap // {
                  bind = _bind // {
                    dev = _dev ++ [
                      "/dev/dri"
                      "/dev/nvidia0"
                      "/dev/nvidiactl"
                      "/dev/nvidia-modeset"
                      "/dev/nvidia-uvm"
                      "/dev/nvidia-uvm-tools"
                    ];
                  };
                };
              };
          }).config.env;
      novirt = (!osConfig.services.qemuGuest.enable);
      progs =
        upper.progs
        // (with pkgs; rec {
          scala_3 = pkgs.scala_3.override { jre = jre; };
          pnpm = pkgs.pnpm.override { inherit nodejs-slim; };
          # wrapThunderbird → wrapFirefox extraPolicies (nixpkgs-native; see
          # pkgs/applications/networking/browsers/firefox/wrapper.nix).
          mailXdgOpenHandlers = {
            Handlers = {
              schemes = {
                http = {
                  action = "useHelperApp";
                  ask = false;
                  handlers = [
                    {
                      name = "xdg-open";
                      path = "${pkgs.xdg-utils}/bin/xdg-open";
                    }
                  ];
                };
                https = {
                  action = "useHelperApp";
                  ask = false;
                  handlers = [
                    {
                      name = "xdg-open";
                      path = "${pkgs.xdg-utils}/bin/xdg-open";
                    }
                  ];
                };
              };
            };
          };
          betterbird =
            (inputs.mio-betterbird.packages.${pkgs.stdenv.hostPlatform.system}.betterbird).override
              {
                extraPolicies = mailXdgOpenHandlers;
              };
          thunderbird-esr' = pkgs.thunderbird-esr.override {
            extraPolicies = mailXdgOpenHandlers;
          };
          mcpelauncher-ui-qt = pkgs.mcpelauncher-ui-qt;
          # cannot get bwrapper to work with mcpe login page
          mcpelauncher-ui-qt_failedAttempt1 = mkBwrapper {
            mounts = {
              read = [ "/etc/fonts" ];
              readWrite = [
              ];
            };
            app = {
              package = pkgs.mcpelauncher-ui-qt;
              runScript = "mcpelauncher-ui-qt";
            };
            flatpak.manifestFile = pkgs.fetchurl {
              url = "https://github.com/flathub/io.mrarm.mcpelauncher/raw/refs/heads/master/io.mrarm.mcpelauncher.json";
              hash = "sha256-GvR9+DafntPD6eV+gq3ElXQ4gnETF4aUGkWTVlOJ2H8=";
            };
          };
          # login doesn't save, but otherwise works fine
          mcpelauncher-ui-qt_slightlyfailed = mioPak (
            { sloth, ... }:
            {
              app.package = pkgs.mcpelauncher-ui-qt;
              dbus.enable = true;
              dbus.policies = {
                "org.freedesktop.portal.Desktop" = "talk";
                "org.freedesktop.portal.Documents" = "talk";
                "org.freedesktop.portal.Settings" = "talk";
                "org.freedesktop.DBus" = "talk";
                "ca.desrt.dconf" = "talk";
                "org.gnome.Mutter.IdleMonitor" = "talk"; # harmless if absent
              };
              flatpak.appId = "io.mrarm.mcpelauncher";
              bubblewrap = {
                network = true;

                bind.ro = [
                  "/etc"
                  "/sys"
                ];
                bind.rw = [
                  (sloth.concat' sloth.homeDir "/.local/share/mcpelauncher")
                  (sloth.concat' sloth.homeDir "/.cache/mcpelauncher-webview")
                  (sloth.env "XDG_RUNTIME_DIR")
                  "/run"
                ];
              };
            }
          );
          # mostly working but scenery broken!
          flightgear_failedAttempt1 = mkBwrapper {
            app = {
              package = pkgs.flightgear;
              runScript = "fgfs";
            };
            flatpak.manifestFile =
              let
                yaml = pkgs.fetchurl {
                  url = "https://github.com/flathub/org.flightgear.FlightGear/raw/refs/heads/master/org.flightgear.FlightGear.yaml";
                  hash = "sha256-xsbjEftN0Kf7igK7ddfLCJPgT2IChbLA4Qdk9z9M4cE=";
                };
              in
              # https://discourse.nixos.org/t/how-to-convert-yaml-nix-object/23755/2
              # https://github.com/cdepillabout/stacklock2nix/blob/65a34bec929e7b0e50fdf4606d933b13b47e2f17/nix/build-support/stacklock2nix/read-yaml.nix
              runCommand "from-yaml" {
                nativeBuildInputs = [ remarshal ];
              } "remarshal -if yaml -i \"${yaml}\" -of json -o \"$out\"";
          };
          zulip = mioPak (
            { sloth, ... }:
            {
              app.package = hardenedPkg pkgs.zulip;
              dbus.enable = true;
              dbus.policies = {
                "org.freedesktop.portal.Desktop" = "talk";
                "org.freedesktop.portal.Documents" = "talk";
                "org.freedesktop.portal.Settings" = "talk";
                "org.freedesktop.DBus" = "talk";
                "ca.desrt.dconf" = "talk";
                #"org.freedesktop.Notifications" = "talk"; # TODO: tray icon still not fixed
              };
              flatpak.appId = "org.zulip.Zulip";
              bubblewrap = {
                network = true;

                bind.ro = [
                  "/etc"
                  "/sys"
                ];
                bind.rw = [
                  (sloth.concat' sloth.homeDir "/.config/Zulip")
                  (sloth.env "XDG_RUNTIME_DIR")
                  "/run"
                ];
              };
            }
          );
          inherit librewolf_declarative_extension_args;
          # librewolf-bin-unwrapped is missing enableAddonSigning/enableAddonSideload
          # that wrapper.nix requires when nixExtensions are passed. Patch them in.
          librewolf-bin-unwrapped = pkgs.librewolf-bin-unwrapped.overrideAttrs (_: {
            enableAddonSigning = false;
            enableAddonSideload = true;
          });
          librewolf_for_firejail =
            if config.use_librewolf_bin then librewolf_for_firejail_bin else librewolf_for_firejail_src;
          librewolf_for_firejail_bin = cleanPkg (
            wrapFirefox librewolf-bin-unwrapped {
              # from nixpkgs
              pname = "librewolf-bin";
              extraPrefsFiles = [
                "${librewolf-bin-unwrapped}/lib/librewolf-bin-${librewolf-bin-unwrapped.version}/librewolf.cfg"
              ];
              extraPoliciesFiles = [
                "${librewolf-bin-unwrapped}/lib/librewolf-bin-${librewolf-bin-unwrapped.version}/distribution/extra-policies.json"
              ];
              # for firejail:
              # https://forum.manjaro.org/t/browsers-like-firefox-require-xdg-desktop-portal-package-to-use-os-default-file-manager/106933
              # keep file picker in firejail - more obvious what file cannot be picked - bug that picker with portal can still only pick files in firejail.
              # lockPref("widget.use-xdg-desktop-portal.file-picker", 1);
              extraPrefs = ''
                lockPref("widget.use-xdg-desktop-portal.file-picker", 2);
                lockPref("widget.use-xdg-desktop-portal.location", 1);
                lockPref("widget.use-xdg-desktop-portal.mime-handler", 1);
                lockPref("widget.use-xdg-desktop-portal.open-uri", 1);
                lockPref("widget.use-xdg-desktop-portal.settings", 1);
              '';
            }
            // librewolf_declarative_extension_args
          );
          librewolf_for_firejail_src = cleanPkg (
            wrapFirefox librewolf-unwrapped {
              # from nixpkgs
              inherit (librewolf-unwrapped) extraPrefsFiles extraPoliciesFiles;
              libName = "librewolf";
              # for firejail:
              # https://forum.manjaro.org/t/browsers-like-firefox-require-xdg-desktop-portal-package-to-use-os-default-file-manager/106933
              # keep file picker in firejail - more obvious what file cannot be picked - bug that picker with portal can still only pick files in firejail.
              # lockPref("widget.use-xdg-desktop-portal.file-picker", 1);
              extraPrefs = ''
                lockPref("widget.use-xdg-desktop-portal.file-picker", 2);
                lockPref("widget.use-xdg-desktop-portal.location", 1);
                lockPref("widget.use-xdg-desktop-portal.mime-handler", 1);
                lockPref("widget.use-xdg-desktop-portal.open-uri", 1);
                lockPref("widget.use-xdg-desktop-portal.settings", 1);
              '';
            }
            // librewolf_declarative_extension_args
          );
          librewolf'_for_firejail =
            if config.use_librewolf_bin then librewolf'_for_firejail_bin else librewolf'_for_firejail_src;
          librewolf'_for_firejail_bin = cleanPkg (
            wrapFirefox librewolf-bin-unwrapped {
              # from nixpkgs
              pname = "librewolf-bin";
              extraPrefsFiles = [
                "${librewolf-bin-unwrapped}/lib/librewolf-bin-${librewolf-bin-unwrapped.version}/librewolf.cfg"
              ];
              extraPoliciesFiles = [
                "${librewolf-bin-unwrapped}/lib/librewolf-bin-${librewolf-bin-unwrapped.version}/distribution/extra-policies.json"
              ];
              # for firejail:
              # https://forum.manjaro.org/t/browsers-like-firefox-require-xdg-desktop-portal-package-to-use-os-default-file-manager/106933
              # keep file picker in firejail - more obvious what file cannot be picked - bug that picker with portal can still only pick files in firejail.
              # lockPref("widget.use-xdg-desktop-portal.file-picker", 1);
              extraPrefs = librewolf_customize_prefs + ''
                lockPref("widget.use-xdg-desktop-portal.file-picker", 2);
                lockPref("widget.use-xdg-desktop-portal.location", 1);
                lockPref("widget.use-xdg-desktop-portal.mime-handler", 1);
                lockPref("widget.use-xdg-desktop-portal.open-uri", 1);
                lockPref("widget.use-xdg-desktop-portal.settings", 1);
              '';
            }
            // librewolf_declarative_extension_args
          );
          librewolf'_for_firejail_src = cleanPkg (
            wrapFirefox librewolf-unwrapped {
              # from nixpkgs
              inherit (librewolf-unwrapped) extraPrefsFiles extraPoliciesFiles;
              libName = "librewolf";
              # for firejail:
              # https://forum.manjaro.org/t/browsers-like-firefox-require-xdg-desktop-portal-package-to-use-os-default-file-manager/106933
              # keep file picker in firejail - more obvious what file cannot be picked - bug that picker with portal can still only pick files in firejail.
              # lockPref("widget.use-xdg-desktop-portal.file-picker", 1);
              extraPrefs = librewolf_customize_prefs + ''
                lockPref("widget.use-xdg-desktop-portal.file-picker", 2);
                lockPref("widget.use-xdg-desktop-portal.location", 1);
                lockPref("widget.use-xdg-desktop-portal.mime-handler", 1);
                lockPref("widget.use-xdg-desktop-portal.open-uri", 1);
                lockPref("widget.use-xdg-desktop-portal.settings", 1);
              '';
            }
            // librewolf_declarative_extension_args
          );
          discord = pkgs.discord.override {
            withVencord = true;
            withOpenASAR = true;
          };
        });

      pkgs-simple = import inputs.nixpkgs {
        config = osConfig.nixpkgs.config // {
          cudaSupport = false;
          rocmSupport = false;
        };
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [ inputs.nur.overlays.default ];
      };
      pkgs' = import inputs.nixpkgs {
        config = osConfig.nixpkgs.config;
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [ inputs.nur.overlays.default ];
      };

      script =
        let
          # env NIX_REMOTE=daemon -> workaround for https://github.com/NixOS/nixpkgs/issues/220990
          cmd = action: ''
            sudo ${lib.optionalString config.config_swit_inhibit "${config.systemd.package}/bin/systemd-inhibit "}env NIX_REMOTE=daemon ${lib.getExe pkgs.nixos-rebuild-ng} ${action} --flake . --log-format internal-json ${lib.optionalString config.config_impure "--impure "}"$@" |& ${pkgs.nix-output-monitor}/bin/nom --json
          '';
          publicFlakeLock = false;
          upCmd = ''
            set -e
            set -o pipefail
            if [ -d ~/Documents/config/nixos ]; then
              cd ~/Documents/config/nixos
            else
              cd /Users/*/Documents/config/nixos
            fi
            git config pull.rebase false
            sudo true # sudo with pipe can cause issues when sudo wants a password. this pre-authenticates
            git pull --no-edit
            ${lib.optionalString publicFlakeLock ''
              if [ -d ../../config-public ]; then
                cd ../../config-public/nixos
                git config pull.rebase false
                git pull --no-edit
                nix flake update
                git add flake.lock
                git commit -m "nixos: lockup" || true
                git push
                cd ../../config/nixos
                git pull --no-edit https://github.com/mio-aotearoa/config-public.git
              else
                echo "[WARNING] ../../config-public does not exist" >&2
            ''}
              git pull --no-edit https://github.com/mio-aotearoa/config-public.git
              ${lib.getExe config.nix.package} flake update
              git add flake.lock
              git commit -m "nixos: lockup" || true
            ${lib.optionalString publicFlakeLock ''
              fi
            ''}
            git push &
          '';
          fetchCmd = ''
            set -e
            set -o pipefail
            if [ -d ~/Documents/config/nixos ]; then
              cd ~/Documents/config/nixos
            else
              cd /Users/*/Documents/config/nixos
            fi
            git config pull.rebase false
            sudo true # sudo with pipe can cause issues when sudo wants a password. this pre-authenticates
            (git -c http.lowSpeedLimit=10000 -c http.lowSpeedTime=10 -c core.sshCommand="ssh -o ConnectTimeout=15" pull --no-edit && git -c http.lowSpeedLimit=10000 -c http.lowSpeedTime=10 -c core.sshCommand="ssh -o ConnectTimeout=15" pull --no-edit https://github.com/mio-aotearoa/config-public.git) || true
            git push &
          '';
        in
        {
          upgrade = lib.mkIf (config.system.nixos.tags == [ ] && !config.system.etc.overlay.enable) (
            pkgs.writeShellScriptBin "upgrade" ''
              ${upCmd}
              ${cmd "switch"}
            ''
          );
          upboot = pkgs.writeShellScriptBin "upboot" ''
            ${upCmd}
            ${cmd "boot"}
          '';
          switch = lib.mkIf (config.system.nixos.tags == [ ] && !config.system.etc.overlay.enable) (
            pkgs.writeShellScriptBin "swit" ''
              ${fetchCmd}
              ${cmd "switch"}
            ''
          );
          boot = pkgs.writeShellScriptBin "boot" ''
            ${fetchCmd}
            ${cmd "boot"}
          '';
        };

      hardened-slow =
        osConfig.services.displayManager.defaultSession != "steam"
        && !(osConfig.jovian.steam.enable or false);
      # DETAILS REMOVED
      filterExistingGroups =
        groups: builtins.filter (group: builtins.hasAttr group osConfig.users.groups) groups;
      agentCommonGroups = [
        "users"
      ];
      commonGroups =
        agentCommonGroups
        ++ filterExistingGroups [
          "networkmanager"
          "audio"
          "jackaudio"
          "adbusers"
          "openrazer"
          "pipewire"
          "pulse-access"
          "realtime"
          "dialout" # for serial ports
          #"input" # for bongocat
          "vboxusers"
          "scanner"
          "lp"
          "render"
          "video"
        ];
      commonAdminGroups = commonGroups ++ [
        "wheel"
      ];
      extraAdminGroups =
        commonAdminGroups
        ++ filterExistingGroups [
          "kvm"
          "docker"
          "corectrl"
          "wireshark"
          "wireguard"
        ];
      /*
        evalValue =
          expr:
          (lib.evalModules {
            modules = [
              (
                { lib, ... }:
                {
                  options._value = lib.mkOption {
                    type = lib.types.anything;
                    default = null;
                  };
                  osConfig._value = expr;
                }
              )
            ];
          }).osConfig._value;
      */
      wrapPkg =
        suffix: args: pkg:
        pkgs.symlinkJoin (
          lib.filterAttrs (_: v: v != null) {
            pname = pkg.pname or null;
            version = pkg.version or null;
            meta = lib.filterAttrs (_: v: v != null) {
              priority = pkg.meta.priority or null;
              mainProgram = pkg.meta.mainProgram or null;
            };
            name = "${pkg.name}-${suffix}";
            paths = [ pkg ];
            nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
            postBuild = ''
              for program in "${pkg}/bin/"*; do
                if [[ -f "$program" && -x "$program" ]]; then
                  rm "$out/bin/$(basename "$program")"
                  makeWrapper "$program" "$out/bin/$(basename "$program")" ${
                    builtins.replaceStrings [ "\n" ] [ " " ] args
                  }
                fi
              done
              if [ -d "$out/share/dbus-1/services" ] && [ -n "$(ls "$out/share/dbus-1/services")" ]; then
                rm -fr "$out/share/dbus-1/services"/*
                cp --force --dereference --recursive "${pkg}/share/dbus-1/services/"* "$out/share/dbus-1/services/"
                substituteInPlace $out/share/dbus-1/services/*.service \
                  --replace-quiet ${pkg}/bin $out/bin
              fi
            '';
          }
        );
      # https://github.com/surfaceflinger/notflake/blob/c71bd18a369b652b2a2224225da938c7af235636/packages/timedoctor-desktop/default.nix#L36
      # https://github.com/NixOS/nixpkgs/blob/a95622ea7c80a4fd67cae6be55516bdb92e193a8/nixos/modules/config/malloc.nix#L13
      allocator_graphene = "${pkgs.graphene-hardened-malloc}/lib/libhardened_malloc.so";
      # https://github.com/NixOS/nixpkgs/blob/b4fd65b198c599cbe814fcb9f42d25d021595ec9/nixos/modules/config/malloc.nix#L55
      allocator-scudo =
        let
          platformMap = {
            aarch64-linux = "aarch64";
            x86_64-linux = "x86_64";
          };

          systemPlatform =
            platformMap.${pkgs.stdenv.hostPlatform.system}
              or (throw "scudo not supported on ${pkgs.stdenv.hostPlatform.system}");
        in
        "${pkgs.llvmPackages.compiler-rt}/lib/linux/libclang_rt.scudo_standalone-${systemPlatform}.so";
      hardenedPkg =
        pkg:
        let
          debugEnabled = config.hardenedPkgDebug or true;
          debugArgs = lib.optionalString debugEnabled ''--set HARDENED_BY "${pkg.name}"'';
        in
        wrapPkg "hardened" ''--inherit-argv0 --set LD_PRELOAD "${allocator-scudo}" ${debugArgs}'' pkg;
      hardestPkg = wrapPkg "hardest" ''--inherit-argv0 --set LD_PRELOAD "${allocator_graphene}"'';
      cleanPkg = wrapPkg "clean" "--inherit-argv0 --unset LD_PRELOAD";
      wrapGdkScale = wrapPkg "scale" "--inherit-argv0 --set GDK_SCALE 2";
      offloadPkg =
        pkg:
        if (!(osConfig.hardware.nvidia.enabled && osConfig.hardware.nvidia.prime.offload.enable)) then
          pkg
        else
          wrapPkg "offloaded" ''
            --inherit-argv0 
            --set __NV_PRIME_RENDER_OFFLOAD 1 
            --set __NV_PRIME_RENDER_OFFLOAD_PROVIDER NVIDIA-G0 
            --set __GLX_VENDOR_LIBRARY_NAME nvidia 
            --set __VK_LAYER_NV_optimus NVIDIA_only'' pkg;
      # https://github.com/dune3d/dune3d/issues/87#issuecomment-2095816938
      pkg_gl-prefer-gl =
        pkg:
        if config.hardware.nvidia.enabled then
          wrapPkg "gl-prefer-gl" ''
            --inherit-argv0 
            --set GDK_DEBUG "gl-prefer-gl"'' pkg
        else
          pkg;
      # https://github.com/tauri-apps/tauri/issues/10702
      fixTauriPkg =
        pkg:
        if (!osConfig.hardware.nvidia.enabled) then
          pkg
        else
          wrapPkg "tauri-patched" "--inherit-argv0 --set __NV_DISABLE_EXPLICIT_SYNC 1" pkg;
      wrapPrio = lib.setPrio 0; # higher than gnome module, lower than firejail

      cudaSupport = osConfig.nixpkgs.config.cudaSupport or false;
      rocmSupport = osConfig.nixpkgs.config.rocmSupport or false;

      cudaOrRocmSupport = cudaSupport || rocmSupport;

      nixpkgsPatch_backup =
        nixpkgs0:
        let
          nixpkgs-drv = pkgs.applyPatches {
            name = "nixpkgs-patched";
            src = nixpkgs0;
            patches = with pkgs; [
            ];
          };
          nixpkgs =
            (import "${nixpkgs-drv}/flake.nix").outputs {
              self = nixpkgs;
            }
            // {
              outPath = toString nixpkgs-drv;
              # for https://github.com/hercules-ci/flake-parts/blob/f7c1a2d347e4c52d5fb8d10cb4d94b5884e546fb/modules/perSystem.nix#L113
              _type = "flake";
            };
        in
        nixpkgs;
      # PRs #555282 (apfs) and #555135 (ryzen-smu) merged upstream; no patches needed.
      nixpkgsPatch = nixpkgs0: nixpkgs0;

      pkgs-stable = import inputs.nixpkgs-stable {
        config = config.nixpkgs.config;
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
        ];
      };
      pkgs-pin = import inputs.nixpkgs-pin {
        config = osConfig.nixpkgs.config;
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.nur.overlays.default
          inputs.chaotic.overlays.default
        ];
      };
      pkgs-pin' = import inputs.nixpkgs-pin {
        config = osConfig.nixpkgs.config // {
          cudaSupport = false;
          rocmSupport = false;
        };
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.nur.overlays.default
          inputs.chaotic.overlays.default
        ];
      };
      pkgs-pin2 = import inputs.nixpkgs-pin2 {
        config = osConfig.nixpkgs.config;
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.nur.overlays.default
          inputs.chaotic.overlays.default
        ];
      };
      pkgs-pin2' = import inputs.nixpkgs-pin2 {
        config = osConfig.nixpkgs.config // {
          cudaSupport = false;
          rocmSupport = false;
        };
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.nur.overlays.default
          inputs.chaotic.overlays.default
        ];
      };
      pkgs-pin3 = import inputs.nixpkgs-pin3 {
        config = osConfig.nixpkgs.config;
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.nur.overlays.default
          inputs.chaotic.overlays.default
        ];
      };
      pkgs-pin3' = import inputs.nixpkgs-pin3 {
        config = osConfig.nixpkgs.config // {
          cudaSupport = false;
          rocmSupport = false;
        };
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.nur.overlays.default
          inputs.chaotic.overlays.default
        ];
      };
      pkgs-pin4 = import inputs.nixpkgs-pin4 {
        config = osConfig.nixpkgs.config;
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.nur.overlays.default
          inputs.chaotic.overlays.default
        ];
      };
      pkgs-new = import inputs.nixpkgs-new {
        config = osConfig.nixpkgs.config;
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.nur.overlays.default
          inputs.chaotic.overlays.default
        ];
      };
      pkgs-nocuda =
        # avoid infinite recursion, cannot use this if optimization. because pkgs-nocuda is used in cuda.nix
        /*
          if (!(osConfig.nixpkgs.config.cudaSupport or false)) then
            pkgs
          else
        */
        import inputs.nixpkgs {
          config = osConfig.nixpkgs.config // {
            cudaSupport = false;
          };
          system = osConfig.nixpkgs.system;
          overlays = [
            inputs.nur.overlays.default
          ];
        };
      pkgs-pin-nocuda =
        if (!(osConfig.nixpkgs.config.cudaSupport or false)) then
          pkgs-pin
        else
          import inputs.nixpkgs-pin {
            config = osConfig.nixpkgs.config // {
              cudaSupport = false;
            };
            system = osConfig.nixpkgs.system;
            overlays = [
              inputs.nur.overlays.default
            ];
          };
      pkgs-new-nocuda =
        if (!(osConfig.nixpkgs.config.cudaSupport or false)) then
          pkgs-new
        else
          import inputs.nixpkgs-new {
            config = osConfig.nixpkgs.config // {
              cudaSupport = false;
            };
            system = osConfig.nixpkgs.system;
            overlays = [
              inputs.nur.overlays.default
            ];
          };
      pkgs-small = import inputs.nixpkgs-small {
        config = osConfig.nixpkgs.config;
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.nur.overlays.default
        ];
      };
      pkgs-unstable = import inputs.nixpkgs-unstable {
        config = osConfig.nixpkgs.config;
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.chaotic.overlays.default
        ];
      };
      pkgs-chaotic = import (nixpkgsPatch inputs.chaotic.inputs.nixpkgs) {
        config = osConfig.nixpkgs.config;
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.chaotic.overlays.default
        ];
      };
      pkgs-chaotic_pin = import (nixpkgsPatch inputs.chaotic_pin.inputs.nixpkgs) {
        config = osConfig.nixpkgs.config;
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.chaotic_pin.overlays.default
        ];
      };
      pkgs-chaotic' = import (nixpkgsPatch inputs.chaotic.inputs.nixpkgs) {
        config = config.nixpkgs.config // {
          cudaSupport = false;
          rocmSupport = false;
        };
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.chaotic.overlays.default
        ];
      };
      pkgs-chaotic-ff-nightly' = pkgs-chaotic';
      /*
        pkgs-chaotic-ff-nightly' = import inputs.chaotic-ff-nightly.inputs.nixpkgs {
          config = config.nixpkgs.config // {
            cudaSupport = false;
            rocmSupport = false;
          };
          system = pkgs.stdenv.hostPlatform.system;
          overlays = [
            inputs.chaotic-ff-nightly.overlays.default
          ];
        };
      */
      pkgs-2505 = import inputs.nixpkgs-2505 {
        config = osConfig.nixpkgs.config;
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
        ];
      };
      # needs qtwebengine-5.15.19, don't compile from source code.
      pkgs-qtwebengine5 = import inputs.nixpkgs {
        config = osConfig.nixpkgs.config;
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          (final: prev: {
            libsForQt5 = pkgs-2505.libsForQt5;
          })
        ];
      };

      # https://www.reddit.com/r/NixOS/comments/1htxgly/comment/m5ioyg0
      # this is a custom package, add this in `environment.systemPackages`
      breeze-cursor-default-theme = pkgs.runCommandLocal "breeze-cursor-default-theme" { } ''
        mkdir -p $out/share/icons

        ln -s ${pkgs.kdePackages.breeze}/share/icons/breeze_cursors $out/share/icons/default
      '';

      has-steam = osConfig.programs.steam.enable || (osConfig.jovian.steam.enable or false);

      boot-to-steam =
        (osConfig.jovian.steam.autoStart or false)
        || (
          osConfig.services.displayManager.defaultSession == "steam"
          && osConfig.services.displayManager.autoLogin.enable
        );
      is-jovian = osConfig.jovian.steam.enable or false;

      # Pass the caller's config/osConfig — avoids recursion when a module both
      # sets display-manager options and reads kdeDMEnabled in the same merge.
      kdeDMEnabledFor =
        cfg:
        cfg.services.displayManager.sddm.enable || cfg.services.displayManager.plasma-login-manager.enable;

      usualDMEnabledFor =
        cfg:
        cfg.services.displayManager.sddm.enable
        || cfg.services.displayManager.plasma-login-manager.enable
        || cfg.services.displayManager.gdm.enable
        || cfg.services.xserver.displayManager.lightdm.enable
        || cfg.services.xserver.enable;

      microarchFor = cfg: cfg.microarch;
      atleastV3For =
        cfg:
        assert pkgs.stdenv.hostPlatform.isx86_64;
        lib.elem (microarchFor cfg) [
          "v3"
          "v4"
          "zen4"
          "intel-ultra-xe"
        ];
      atleastV4For =
        cfg:
        assert pkgs.stdenv.hostPlatform.isx86_64;
        lib.elem (microarchFor cfg) [
          "v4"
          "zen4"
          "intel-ultra-xe"
        ];
      qtIsPreferredFor = cfg: kdeDMEnabledFor cfg;

      # Legacy osConfig-based aliases (fine when the module does not set these options).
      kdeDMEnabled = kdeDMEnabledFor osConfig;
      qtIsPreferred = qtIsPreferredFor osConfig;
      usualDMEnabled = usualDMEnabledFor osConfig;
      atleastV3 = atleastV3For osConfig;
      atleastV4 = atleastV4For osConfig;
    });
in
this
// {
  scopeFor =
    cfg:
    this
    // {
      kdeDMEnabled = this.kdeDMEnabledFor cfg;
      usualDMEnabled = this.usualDMEnabledFor cfg;
      qtIsPreferred = this.qtIsPreferredFor cfg;
      atleastV3 = this.atleastV3For cfg;
      atleastV4 = this.atleastV4For cfg;
      hasAntigravity = this.hasAntigravityFor cfg;
      hasCursor = this.hasCursorFor cfg;
      isLix = this.isLixFor cfg;
    };
}
