{ den, ... }: {
  den.aspects.multiuser = {
    description = "Multi user gui system";
    nixos =
      args@{
        config,
        inputs,
        lib,
        pkgs,
        system,
        _include,
        ...
      }:
      with _include;
      {
        services.pulseaudio.systemWide = true;
        services.pipewire = {
          systemWide = true;
        };
      };
  };
  den.aspects.nix-idle = {
    description = "lower prio for nix daemons";
    nixos =
      args@{
        config,
        inputs,
        lib,
        pkgs,
        system,
        _include,
        ...
      }:
      with _include;
      {
        # https://discourse.nixos.org/t/can-i-set-the-nice-level-for-nix-build-processes/10596/4
        nix.daemonCPUSchedPolicy = lib.mkIf config.nix_builder_nicer "idle";
        nix.daemonIOSchedClass = lib.mkIf config.nix_builder_nicer "idle";
        # https://github.com/NixOS/nix/issues/11088#issuecomment-3509017731
        systemd.services.nix-daemon.serviceConfig = lib.optionalAttrs config.nix_builder_nicer {
          Nice = lib.mkForce 15;
          IOSchedulingClass = lib.mkForce "idle";
        };
      };
  };
  den.aspects.common = {
    description = "Shared base configuration for NixOS and nix-darwin";
    includes = [
      den.aspects.nix-idle
      den.aspects.multiuser
      den.aspects.common-hidden
      den.aspects.overlays
      den.aspects.basic
      den.aspects.options
      den.aspects.fprint-fix
      den.aspects.nix-ld
      den.aspects.nixpkgs-workaround
      den.aspects.customize
      den.aspects.ccache
      #den.aspects.auto-allocate-uids # conflicts with ccache?
      den.aspects.sudo-fprint-ssh-bypass
      den.aspects.harmonia_module_definition
      den.aspects.token
      den.aspects.hardened
      den.aspects.nixbuild
    ];
    os =
      args@{
        config,
        inputs,
        lib,
        pkgs,
        system,
        _include,
        ...
      }:
      with _include;
      let
        isLix = isLixFor config;
      in
      {
        programs.fish.enable = true;
        programs.fish.useBabelfish = true;

        system.configurationRevision = inputs.self.sourceInfo.shortRev or inputs.self.dirtyShortRev or null;

        nixpkgs.config.allowUnfree = false;
        nixpkgs.config.allowUnfreePredicate = allowUnfreePredicate;
        nixpkgs.config.allowNonSource = false;
        nixpkgs.config.allowNonSourcePredicate = allowNonSourcePredicate;
        #nixpkgs.config.allowAliases = false;
        nixpkgs.config.allowDeprecatedx86_64Darwin = "force"; # hide deprecation warning. we aleady know.

        fonts = {
          packages =
            with pkgs;
            [
              corefonts
              vista-fonts
              vista-fonts-cht
              vista-fonts-chs
              # https://github.com/Lyndeno/apple-fonts.nix/blob/master/flake.nix
              inputs.apple-fonts.packages."${system}".sf-pro
              inputs.apple-fonts.packages."${system}".sf-compact
              inputs.apple-fonts.packages."${system}".sf-mono
              inputs.apple-fonts.packages."${system}".ny
            ]
            ++ lib.optionals config.ridiculous_fonts [
              google-fonts
              # https://github.com/brsvh/chinese-fonts-overlay/blob/main/flake.nix
              inputs.chinese-fonts-overlay.packages."${system}".windows-fonts
            ];
        };

        nixpkgs.config.problems.handlers = {
          "sublimetext4".removal = "ignore";
          "gtk+".broken = "ignore"; # gtk2 used by: onlyoffice, lutris
        };
        nixpkgs.config.permittedInsecurePackages =
          with pkgs;
          [
            # https://github.com/NixOS/nixpkgs/commit/abfd73f84c823ed3353e1e9ac485b1fbdda29bdc
            "firefox-esr-140-bin-unwrapped"
            "firefox-esr-140-bin-unwrapped-140.17.0esr"
          ]
          ++ map (pkg: pkg.name) [
            electron_41
            pnpm_10_29_2
            #jetbrains.idea-oss
            #  Ventoy uses binary blobs which can't be trusted to be free of malware or compliant to their licenses.
            ventoy
            ventoy-full-gtk
            ventoy-full-qt
          ];

        nix = {
          package = lib.mkDefault (
            # is latest nix broken on darwin?
            if pkgs.stdenv.hostPlatform.isDarwin then pkgs-pin4.nix else pkgs.nixVersions.latest
          );
          settings = {
            sandbox = if pkgs.stdenv.hostPlatform.isDarwin then "relaxed" else true;
            auto-optimise-store = true;
            lint-url-literals = lib.mkIf (!isLix) "fatal";
            experimental-features = [
              "nix-command"
              "flakes"
              "impure-derivations"
            ]
            ++ lib.optionals (!isLix) [
              "blake3-hashes"
            ];
          };
        };
        systemPackages_clean = [
          inputs.iets.packages.${pkgs.stdenv.hostPlatform.system}.default
        ];
      };
    nixos =
      args@{
        config,
        inputs,
        lib,
        pkgs,
        system,
        options,
        ...
      }:
      let
        _include = (args._include or import ../nixos/include.nix args);
        flakeShortRev =
          let
            flake = inputs.self;
          in
          if flake.sourceInfo ? shortRev && flake.sourceInfo.shortRev != null then
            flake.sourceInfo.shortRev
          else if flake ? dirtyShortRev && flake.dirtyShortRev != null then
            flake.dirtyShortRev
          else
            lib.warn ''
              common: flake source lacks shortRev and dirtyShortRev; using "dirty" suffix fallback
            '' "dirty";
      in
      with _include;
      {
        _module.args._include = _include;

        imports = [
          ../nixos/skip-lockscreen-click
          #./lix.nix
          #inputs.determinate.nixosModules.default
          "${inputs.nix-flatpak}/modules/nixos.nix"
          #inputs.musnix.nixosModules.musnix
          inputs.nix-index-database.nixosModules.nix-index
          #inputs.copyparty.nixosModules.default
          #inputs.chaotic.nixosModules.default
          inputs.impermanence.nixosModules.impermanence
          inputs.nixpkgs.nixosModules.notDetected
          #inputs.stylix.nixosModules.stylix
          inputs.chaotic.nixosModules.zfs-impermanence-on-shutdown # inputs.nur.legacyPackages."${system}".repos.mio.modules.zfs-impermanence-on-shutdown
          inputs.mio.legacyPackages."${system}".modules.darling
          inputs.mio.legacyPackages."${system}".modules.wireguird
          inputs.nix-tarmac.nixosModules.default
        ];

        system.extraDependencies =
          (map (input: input.to.path or input.flake) (builtins.attrValues config.nix.registry))
          ++ lib.optionals config.programs.firejail.enable (
            lib.mapAttrsToList (name: value: value.profile) config.programs.firejail.wrappedBinaries
          )
          ++ lib.optionals config.programs.firejail.enable [
            pkgs.firejail
            inputs.mio.packages.${pkgs.stdenv.hostPlatform.system}.firejail-profiles
          ]
          ++ [ ./. ];

        boot.loader.grub.keepBootedSystemEntry = true;

        boot.binfmt.preferStaticEmulators = true;

        # Set your time zone.
        #time.timeZone = lib.mkForce "Pacific/Auckland";
        #services.automatic-timezoned.enable = true;
        time.timeZone = lib.mkIf (config.linux_tz != null) config.linux_tz;
        services.tzupdate.enable = lib.mkIf (config.linux_tz == null) true;
        assertions = [
          {
            assertion = !(config.services.tzupdate.enable && config.services.automatic-timezoned.enable);
            message = "pick one for updating timezone";
          }
          {
            assertion =
              (config.services.tzupdate.enable || config.services.automatic-timezoned.enable)
              -> config.linux_tz == null;
            message = "if you enable tzupdate or automatic-timezoned, linux_tz must be null";
          }
        ];

        home-manager.sharedModules = [
          inputs.plasma-manager.homeModules.plasma-manager
          inputs.vscode-server.homeModules.default
          #inputs.android-nixpkgs.hmModule
          ../users.nix
        ]
        ++ lib.optional config.vicinaeHm.enable inputs.vicinae.homeManagerModules.default
        ++ [
          (
            { lib, ... }:
            {
              home.stateVersion = lib.mkDefault "25.11";
            }
          )
          (
            {
              inputs,
              config,
              pkgs,
              lib,
              osConfig,
              ...
            }@args:
            let
              _include = (args._include or import ../nixos/include.nix args);
            in
            {
              _module.args._include = _include;
            }
          )
          (
            { ... }:
            {
              programs.vscodium.package = progs.vscodium;
            }
          )
        ];
        home-manager.backupFileExtension = "hm-backup-${flakeShortRev}";

        # https://wiki.nixos.org/wiki/Firejail
        programs.firejail = {
          enable =
            (builtins.length (builtins.attrNames config.programs.firejail.wrappedBinaries) > 0)
            && !boot-to-steam;
        };

        boot.zfs.forceImportRoot = false; # It is highly recommended to set it to `false`, the new default from 26.11 on, to reduce the risk of data loss. Alternatively, you can silence this warning by explicitly setting it to `true`.

        security.rtkit.enable = config.services.pipewire.enable || config.services.pulseaudio.enable;
        services.pulseaudio.support32Bit =
          config.services.pulseaudio.enable && pkgs.stdenv.hostPlatform.isx86_64;
        services.pipewire.alsa.support32Bit =
          config.services.pipewire.alsa.enable && pkgs.stdenv.hostPlatform.isx86_64;
        services.jack.alsa.support32Bit =
          config.services.jack.alsa.enable && pkgs.stdenv.hostPlatform.isx86_64;
        services.pipewire.pulse.enable = config.services.pipewire.enable;
        services.pipewire.alsa.enable = config.services.pipewire.enable;

        hardware.enableRedistributableFirmware = true;

        # https://github.com/oxalica/nixos-config/blob/03e0de362290bbfae8615192cdfc03f903f5f583/flake.nix#L78-L85
        # https://github.com/dramforever/config/blob/63be844019b7ca675ea587da3b3ff0248158d9fc/flake.nix#L24-L28
        system.nixos.label =
          with builtins;
          with inputs;
          lib.concatStringsSep "-" (
            (lib.sort (x: y: x < y) config.system.nixos.tags)
            ++ [
              (
                if self.sourceInfo ? lastModifiedDate then
                  "${substring 0 8 self.sourceInfo.lastModifiedDate}.${flakeShortRev}"
                else
                  flakeShortRev
              )
            ]
          );

        programs.ssh.package = hardenedPkg progs.openssh;

        services.gnome.gnome-remote-desktop.enable = !config.services.pulseaudio.enable; # doesn't work with pulseaudio

        # https://wiki.nixos.org/wiki/GNOME - GDM does not show user
        environment.shells = with pkgs; [ zsh ];

        # https://github.com/nix-community/home-manager/issues/108#issuecomment-340397178
        programs.zsh.enable = lib.mkDefault false;

        #stylix = {
        #  enable = true;
        #  image = config.system_background;
        #};

        networking = {
          # Generate host ID from hostname
          hostId = builtins.substring 0 8 (builtins.hashString "sha256" config.networking.hostName);
        };

        nix = {
          nrBuildUsers = 128;
          #gc = {
          #  automatic = true;
          #  dates = "weekly";
          #};
          settings = {
            # https://github.com/NixOS/nixpkgs/blob/b103220c1aabc21529a02a8b52106d451d10cef6/nixos/modules/profiles/hardened.nix#L38C1-L40C1
            allowed-users = [ "@users" ];
            #lazy-trees = true;
            trusted-users = [
              # "root" # root is already trusted by default
              "@wheel"
            ];
          };
          # https://determinate.systems/blog/changelog-determinate-nix-3111/
          # lazy-tree: Lazy trees are currently stable in Determinate Nix and enabled by default for all users. https://docs.determinate.systems/determinate-nix/#determinate-nix-configuration
          #extraOptions = ''
          #  eval-cores = 0 # Evaluate across all cores
          #'';
        };

        i18n.defaultLocale = lib.mkDefault "en_NZ.UTF-8";

        i18n.extraLocaleSettings = {
          LC_ADDRESS = lib.mkDefault "en_NZ.UTF-8";
          LC_IDENTIFICATION = lib.mkDefault "en_NZ.UTF-8";
          LC_MEASUREMENT = lib.mkDefault "en_NZ.UTF-8";
          LC_MONETARY = lib.mkDefault "en_NZ.UTF-8";
          LC_NAME = lib.mkDefault "en_NZ.UTF-8";
          LC_NUMERIC = lib.mkDefault "en_NZ.UTF-8";
          LC_PAPER = lib.mkDefault "en_NZ.UTF-8";
          LC_TELEPHONE = lib.mkDefault "en_NZ.UTF-8";
          LC_TIME = lib.mkDefault "en_NZ.UTF-8";
        };

        networking.firewall.allowedTCPPorts = [
          8080 # temp file share with $ caddy file-server --browse --debug --listen :8080
          18081 # temp file
          1234
          8383 # opensave
        ];

        # https://search.nixos.org/packages
        systemPackages_hardened =
          with pkgs;
          [
            progs.git
            progs.openssh
            #nix-output-monitor

            curl
            wget
            #proto
            smartmontools
            mdbook
            dust
            iotop
            nmap
            nixfmt
            nixfmt-tree
            #caddy # caddy file-server --browse
            #copyparty
            typst
            #dmidecode
            pciutils
            usbutils
            unzip
            zip
            #nvd # https://discourse.nixos.org/t/nvd-simple-nix-nixos-version-diff-tool/12397/21
            uv
            fd
            fzf
            file
            (lib.hiPrio btrfs-progs) # higher prio than builtin btrfs-progs when btrfs is enabled
            inputs.mio.packages.${pkgs.stdenv.hostPlatform.system}.nm2nix
            #inputs.pinix.packages.${pkgs.stdenv.hostPlatform.system}.default
            dos2unix
            openssl
            nur.repos.mio.cb
            catimg
            psmisc
            lz4
            android-tools
            difftastic
            lsof
            imagemagick
            waypipe
            ripgrep
            # unfree:
            p7zip-rar
          ]
          ++ lib.optionals config.services.desktopManager.plasma6.enable (
            with pkgs.kdePackages;
            map (pkg: (lib.hiPrio pkg)) [
              # Note: some packages are broken with hardenedPkg. Only list those known to work here.
              # https://github.com/NixOS/nixpkgs/blob/74a6c30612152d8b186f55f9c8b998f978afd6eb/nixos/modules/services/desktop-managers/plasma6.nix#L70-L218
              kwalletmanager
              kwin
              plasma-systemmonitor
              systemsettings
              # optionalPackages
              okular
              ark
              elisa
              gwenview
              dolphin
              spectacle
            ]
          )
          ++ lib.optionals config.mio_aria2 [
            nur.repos.mio.aria2_patched
            nur.repos.mio.aria2-wrapped
          ];
        systemPackages_clean =
          with pkgs;
          [
            python3
            nix-output-monitor
            (lib.hiPrio config.nix.package)
          ]
          ++ lib.optionals config.services.desktopManager.plasma6.enable (
            with pkgs.kdePackages;
            map (pkg: (lib.hiPrio pkg)) [
              # https://github.com/NixOS/nixpkgs/blob/74a6c30612152d8b186f55f9c8b998f978afd6eb/nixos/modules/services/desktop-managers/plasma6.nix#L70-L218
              # optionalPackages
            ]
          );
        environment.systemPackages =
          with pkgs;
          (lib.optionals
            (
              (config.boot.loader.grub.enable && config.boot.loader.grub.efiSupport)
              || (config.boot.loader.limine.enable && config.boot.loader.limine.efiSupport)
              #|| config.boot.loader.refind.enable # error: The option `boot.loader.refind' can no longer be used since it's been removed. boot.loader.refind has been removed together with pkgs.refind because rEFInd was unmaintained.
            )
            [
              efibootmgr
            ]
          )
          ++ [
            script.upgrade
            script.switch
            script.boot
            script.upboot
          ]
          ++ lib.optionals (!config.mio_aria2) (map hardenedPkg [ aria2 ])
          ++ (map cleanPkg [
            ego
            #  they might execute some binary that doesn't like the grapheneos malloc
            progs.nodejs
            progs.pnpm
          ]);

        programs.nano.package = lib.mkDefault (cleanPkg pkgs.nano);
        programs.nano.enable = true;

        programs.fuse.enable = true;
        programs.fuse.userAllowOther = true;

        # https://zhuanlan.zhihu.com/p/671801498
        fonts = {
          packages =
            with pkgs;
            [
              noto-fonts-color-emoji
              #nerd-fonts.ubuntu-mono
              #nerd-fonts.jetbrains-mono
              #noto-fonts
              #nerd-fonts.noto
              nerd-fonts.fira-code
              #nerd-fonts.sauce-code-pro
              #source-code-pro
              noto-fonts-cjk-sans-static
              noto-fonts-cjk-serif-static
            ]
            ++ lib.optionals config.fonts_evil_c [
              # flatpak com.baidu.NetDisk https://tieba.baidu.com/p/8889052162 https://github.com/qier222/YesPlayMusic/issues/2121
              source-han-sans
              #source-han-mono
              source-han-serif
              wqy_zenhei
              wqy_microhei
            ];
          fontconfig = {
            antialias = true;
            hinting.enable = true;
            defaultFonts =
              if config.fonts_noto then
                {
                  emoji = [ "Noto Color Emoji" ];
                  monospace = [ "FiraCode Nerd Font" ];
                  sansSerif = [ "Noto Sans CJK SC" ];
                  serif = [ "Noto Serif CJK SC" ];
                }
              else
                {
                  emoji = [
                    "SF Pro"
                    "Noto Color Emoji"
                  ];
                  monospace = [
                    "SF Mono"
                    "FiraCode Nerd Font"
                  ];
                  sansSerif = [
                    "SF Pro"
                    "Noto Sans CJK SC"
                  ];
                  serif = [
                    # "New York" is a variable font that renders as hairline-thin in Chromium due to Linux variable font weight bugs.
                    "Noto Serif"
                    "Noto Serif CJK SC"
                  ];
                };
          };
        };

        programs.tmux.package = lib.mkDefault (cleanPkg pkgs.tmux);
        programs.tmux.enable = true;
        programs.tmux.extraConfig = ''
          set -g mouse on
          set -as terminal-features '*:hyperlinks'
        '';

        # https://github.com/nix-community/home-manager/blob/9e3a33c0bcbc25619e540b9dfea372282f8a9740/modules/programs/zsh/default.nix#L166
        #environment.pathsToLink = [ "/share/zsh" ];

        # documentation.enable = lib.mkDefault false;
        # https://discourse.nixos.org/t/solve-slow-man-cache-the-content-addressed-way-but-not-ca-derivation/58463/2
        # documentation.man.cache.enable = lib.mkDefault false;

        hardware.nvidia = {
          package = config.boot.kernelPackages.nvidiaPackages.latest;
        };

        # https://github.com/EmergentMind/nix-config/blob/9a9fefd9ab5ebbaf9530dafdb6d45b734606f645/hosts/common/core/nixos.nix#L25
        security.sudo.extraConfig = "Defaults timestamp_timeout=120";

        # https://discourse.nixos.org/t/logrotate-config-fails-due-to-missing-group-30000/28501/9
        #security.unprivilegedUsernsClone = true;

        # /nix/store/9m6xh63j8mvragnhra8k7rchwxldcrry-systemd-258.2/share/polkit-1/rules.d/10-systemd-logind-root-ignore-inhibitors.rules.example
        security.polkit.extraConfig = ''
          // SPDX-License-Identifier: MIT-0
          //
          // This config file is installed as part of systemd.
          // It may be freely copied and edited (following the MIT No Attribution license).
          //
          // This example can be enabled by symlinking this file to
          // /etc/polkit-1/rules.d/10-systemd-logind-root-ignore-inhibitors.rules

          // Allow the root user to ignore inhibitors when calling reboot etc.
          polkit.addRule(function(action, subject) {
              if ((action.id == "org.freedesktop.login1.power-off-ignore-inhibit" ||
                   action.id == "org.freedesktop.login1.reboot-ignore-inhibit" ||
                   action.id == "org.freedesktop.login1.halt-ignore-inhibit" ||
                   action.id == "org.freedesktop.login1.suspend-ignore-inhibit" ||
                   action.id == "org.freedesktop.login1.hibernate-ignore-inhibit") &&
                  subject.user == "root") {

                  return polkit.Result.YES;
              }
          });
        '';

        security.sudo.execWheelOnly = lib.mkDefault true;

        systemd.tmpfiles.rules = [
          "f /tmp/vscode-skip-server-requirements-check 0644 root root -"
        ];

        #services.flatpak.update.onActivation = true; # maybe need this if we always don't use nixos-rebuild switch - https://github.com/gmodena/nix-flatpak/issues/191
        services.flatpak.uninstallUnmanaged = true;

        services.flatpak.overrides = {
          global = {
            # Force Wayland by default
            Context.sockets = lib.mkIf (!config.services.xserver.enable) [
              "wayland"
              "!x11"
              "!fallback-x11"
            ];
          };
        };

        boot.loader.systemd-boot =
          lib.optionalAttrs (options.boot.loader.systemd-boot ? ambiguousDateFormat)
            {
              includeDistroName = false;
              entryNamePrefix = "#";
              ambiguousDateFormat = true;
              bootCounting.enable = true;
            };

        # https://github.com/fpletz/flake/blob/b8aadc8b398c00a43ca85f28cf420073b030adad/nixos/modules/hardware/thinkpad-x230.nix#L25-L28
        boot.blacklistedKernelModules = [
          "mei_me"
          "mei"
        ];

        # this fix work for sudo but not ego on razer
        /*
          # https://github.com/NixOS/nixpkgs/issues/483867
          systemd.services."polkit-agent-helper@".serviceConfig = {
            PrivateDevices = "no";
            DeviceAllow = [
              "char-mem"
              "char-hidraw"
              "char-video4linux"
            ];
            ProtectHome = "read-only";
          };
        */

        hardware.wirelessRegulatoryDatabase = lib.mkIf (
          config.networking.wireless.enable || config.networking.wireless.iwd.enable
        ) true;
        # https://github.com/NixOS/nixpkgs/issues/25378#issuecomment-1097034289
        # https://github.com/maxhbr/myconfig/blob/766a19abd348fb507d5f2a40bf20d34f937ca58d/hardware/RZ717.nix#L11-L19
        networking.wireless.extraConfig =
          lib.mkIf (config.networking.wireless.enable || config.networking.wireless.iwd.enable)
            ''
              country=${countryCode}
            '';
        boot.extraModprobeConfig =
          lib.mkIf (config.networking.wireless.enable || config.networking.wireless.iwd.enable)
            ''
              options cfg80211 ieee80211_regdom="${countryCode}"
            '';
        #hardware.wireless.regulatoryDomain = lib.mkIf (
        #  config.networking.wireless.enable || config.networking.wireless.iwd.enable
        #) countryCode;

        # https://github.com/NixOS/nixpkgs/issues/432276
        powerManagement.powerDownCommands =
          lib.mkIf
            (
              config.fprintd-plasma_workaround == "powerdown_cmd"
              && config.services.fprintd.enable
              && kdeDMEnabled
            )
            ''
              ${config.systemd.package}/bin/systemctl stop fprintd.service 2>/dev/null || true
            '';
        # Official post-resume hook: WantedBy=sleep.target + Before=sleep.target +
        # RemainAfterExit + StopWhenUnneeded, with pre-sleep in ExecStart and
        # post-resume in ExecStop (systemd.special(7); same shape as NixOS
        # sleep-actions / powerManagement.resumeCommands).
        # Stop fprintd before sleep; after wake wait for USB, restart fprintd, then
        # recycle kscreenlocker_greet (pam_fprintd caches D-Bus in that process and
        # cannot recover from "name owner changed"). Use pkill -f, not -x: Linux
        # comm is TASK_COMM_LEN (15), so -x kscreenlocker_greet never matches.
        # Kill only after restart — an early kill lets Plasma respawn into the
        # restart race window (nixpkgs#432276 / Discourse workarounds).
        # Better WITH fprint_fix (not required).
        systemd.services.fprintd-sleep =
          lib.mkIf
            (
              config.fprintd-plasma_workaround == "delay_restart"
              && config.services.fprintd.enable
              && kdeDMEnabled
            )
            {
              description = "fprintd stop before sleep; restart and recycle Plasma lock greeter after resume";
              wantedBy = [ "sleep.target" ];
              before = [ "sleep.target" ];
              unitConfig.StopWhenUnneeded = true;
              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
                TimeoutStopSec = "15";
                ExecStart = pkgs.writeShellScript "fprintd-pre-sleep" ''
                  ${config.systemd.package}/bin/systemctl stop fprintd.service 2>/dev/null || true
                '';
                ExecStop = pkgs.writeShellScript "fprintd-post-resume" ''
                  ${pkgs.coreutils}/bin/sleep 3
                  ${config.systemd.package}/bin/systemctl restart fprintd.service || true
                  # Wait for fprintd's D-Bus name to appear before killing the locker.
                  i=0
                  while [ $i -lt 8 ]; do
                    ${config.systemd.package}/bin/busctl --system status net.reactivated.Fprint >/dev/null 2>&1 && break
                    ${pkgs.coreutils}/bin/sleep 1
                    i=$((i+1))
                  done
                  # Plasma respawns the greeter while the session stays locked.
                  ${pkgs.procps}/bin/pkill -TERM -f kscreenlocker_greet 2>/dev/null || true
                '';
              };
            };
        # delay_restart_v2: same system sleep hook as delay_restart, but wait until
        # GetDefaultDevice returns a device path before recycling the greeter.
        # busctl name presence alone races ~500ms ahead of USB enumeration; a greeter
        # respawned then gets WorkerResult::Unavailable → m_unavailable=true.
        # Better WITH fprint_fix (not required).
        systemd.services.fprintd-sleep-v2 =
          lib.mkIf
            (
              config.fprintd-plasma_workaround == "delay_restart_v2"
              && config.services.fprintd.enable
              && kdeDMEnabled
            )
            {
              description = "fprintd stop before sleep; restart, wait for device, recycle greeter (v2)";
              wantedBy = [ "sleep.target" ];
              before = [ "sleep.target" ];
              unitConfig.StopWhenUnneeded = true;
              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
                TimeoutStopSec = "25";
                ExecStart = pkgs.writeShellScript "fprintd-pre-sleep-v2" ''
                  ${config.systemd.package}/bin/systemctl stop fprintd.service 2>/dev/null || true
                '';
                ExecStop = pkgs.writeShellScript "fprintd-post-resume-v2" ''
                  ${pkgs.coreutils}/bin/sleep 2
                  ${config.systemd.package}/bin/systemctl restart fprintd.service || true
                  i=0
                  while [ $i -lt 15 ]; do
                    result=$(${pkgs.glib}/bin/gdbus call \
                      --system \
                      --dest net.reactivated.Fprint \
                      --object-path /net/reactivated/Fprint/Manager \
                      --method net.reactivated.Fprint.Manager.GetDefaultDevice \
                      2>/dev/null || true)
                    if echo "$result" | ${pkgs.gnugrep}/bin/grep -q "objectpath"; then
                      break
                    fi
                    ${pkgs.coreutils}/bin/sleep 1
                    i=$((i+1))
                  done
                  ${pkgs.procps}/bin/pkill -TERM -f kscreenlocker_greet 2>/dev/null || true
                '';
              };
            };
        # fingerprint_rearm: long-term approach — patch kscreenlocker to recreate the
        # fingerprint PAM handle once GetDefaultDevice succeeds (no greeter kill).
        # System unit only stops/restarts fprintd around sleep. Requires fprint_fix
        # (asserted in options.nix). Patch: nixos/kscreenlocker-fingerprint-rearm.patch
        nixpkgs.overlays = lib.mkIf (config.fprintd-plasma_workaround == "fingerprint_rearm") [
          (final: prev: {
            kdePackages = prev.kdePackages.overrideScope (
              kfinal: kprev: {
                kscreenlocker = kprev.kscreenlocker.overrideAttrs (old: {
                  patches = (old.patches or [ ]) ++ [
                    ../nixos/kscreenlocker-fingerprint-rearm.patch
                  ];
                });
              }
            );
          })
        ];
        systemd.services.fprintd-sleep-rearm =
          lib.mkIf
            (
              config.fprintd-plasma_workaround == "fingerprint_rearm"
              && config.services.fprintd.enable
              && kdeDMEnabled
            )
            {
              description = "fprintd stop before sleep; restart after resume (fingerprint_rearm)";
              wantedBy = [ "sleep.target" ];
              before = [ "sleep.target" ];
              unitConfig.StopWhenUnneeded = true;
              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
                TimeoutStopSec = "15";
                ExecStart = pkgs.writeShellScript "fprintd-pre-sleep-rearm" ''
                  ${config.systemd.package}/bin/systemctl stop fprintd.service 2>/dev/null || true
                '';
                ExecStop = pkgs.writeShellScript "fprintd-post-resume-rearm" ''
                  ${pkgs.coreutils}/bin/sleep 1
                  ${config.systemd.package}/bin/systemctl restart fprintd.service || true
                '';
              };
            };
      };

    darwin =
      args@{
        config,
        inputs,
        lib,
        pkgs,
        ...
      }:
      let
        _include = args._include or import ../mac/include.nix args;
      in
      with _include;
      {
        _module.args._include = _include;

        imports = [
          (import ../aspect.nix "desktop-full") # cross-platform desktop apps shared with NixOS
          inputs.nix-index-database.darwinModules.nix-index
          inputs.mac-app-util.darwinModules.default
          inputs.home-manager.darwinModules.home-manager
          #./lix.nix
          #inputs.stylix.darwinModules.stylix
          inputs.nix-tarmac.darwinModules.default
        ];

        /*
          environment.systemPackages = [
            (pkgs.linkFarm "system-flake-inputs" (
              lib.mapAttrs (name: input: input.to.path or input.flake) config.nix.registry
            ))
          ];
        */
        # To make the inputs available and signal GC to keep them.
        environment.etc = lib.mapAttrs' (name: input: {
          name = "nix/inputs/${name}";
          value.source = input.to.path or input.flake;
        }) config.nix.registry;

        home-manager.sharedModules = [
          #inputs.chaotic.homeManagerModules.default
          ../mac/users.nix
          inputs.mac-app-util.homeManagerModules.default
          ../users.nix
        ];

        # TODO: breaks activation. how to set it correctly?
        /*
          nix.settings.allowed-users = [
            "@staff"
            "@nixbld"
          ];
        */

        services.mac-app-util.enable = mac-app-util-enabled;

        # List packages installed in system profile. To search by name, run:
        # $ nix-env -qaP | grep wget
        environment.systemPackages = with pkgs; [
          script.upgrade
          script.switch

          # DON'T OVERRIDE MACOS COREUTILS!
          #coreutils
          #findutils
          #gnutar
          #gzip
          #gnused

          curl
          nixtamal
          nano
          lz4
          nixd
          fd
          typstyle
          typst
          wget
          smartmontools
          nmap
          #nix-output-monitor
          android-tools
          update-nix-fetchgit
          #git-repo
          #ccache
          dust
          gnumake
          nur.repos.mio.cb
          texliveFull
          poppler-utils # it provides pdfunite
          img2pdf
          immich-cli
          catimg
          eza
          ripgrep
          bat
          cachix
          fresh-editor
          nix-output-monitor
          #(singleBinary "top" uutils-procps)
          (singleBinary "timeout" coreutils)

          moonlight-qt
          spin
          nixfmt
          nixfmt-tree

          rectangle
          zed-editor
          firebird-emu
          # pear-desktop, progs.librewolf', localsend, element-desktop, zotero,
          # trayscale, qbittorrent-enhanced now come from den.aspects.desktop-full
          # (modules/_desktop-full/shared-apps.nix)
          #firefox_nightly
          famistudio
          octaveFull
          ice-bar
          #iina
          maccy
          keka
          libreoffice
          vlc-bin
          #whisky
          #stats
          #normcap # https://github.com/NixOS/nixpkgs/issues/457668
          #karabiner-elements # not adding login items when installed via nix
          # unfree:
          raycast
          #teams#doesn't work
          vscodium
          #discord # discord wants auto update; it does not work with nix.
          #google-chrome # Out of date, because the updater (pkgs/by-name/go/google-chrome/update.sh) has stopped working, and there does not seem to be another way to get stable URLs to particular Chrome versions.

          # DETAILS REMOVED
        ];
        environment.shells = [
          pkgs.bashInteractive
          pkgs.zsh
        ];

        homebrew.enable = true;
        #homebrew.caskArgs.no_quarantine = true; # Error: Calling the `--[no-]quarantine` switch is disabled! There is no replacement.
        homebrew.global.autoUpdate = false;
        homebrew.caskArgs.language = "en-US";
        homebrew.brews = [
          #"openjdk@11"
          "mas"
          #"typst"
          #"pympress"
          "Dr-Emann/homebrew-tap/applesauce"
          {
            # brew services start tailscale
            name = "tailscale"; # tailscale from homebrew is working better than cask dmg store version when interacting with cloudflare warp
            start_service = true;
            restart_service = "changed";
          }
        ];
        homebrew.taps = [
          "Dr-Emann/homebrew-tap"
          "buo/homebrew-cask-upgrade"
        ];

        programs.bash.completion.enable = true;
        # https://github.com/nix-darwin/nix-darwin/blob/master/modules/programs/zsh/default.nix
        programs.zsh = {
          enable = true;
          # zsh configured per user. disable everything systemwide.
          # workaround for homebrew insecure - https://stackoverflow.com/questions/13762280/zsh-compinit-insecure-directories
          #promptInit = ''autoload -Uz compinit && compinit -u'';
          promptInit = ""; # remember to do ''autoload -Uz compinit && compinit -u'' per user
          enableGlobalCompInit = false;
          enableBashCompletion = false;
        };

        environment.extraInit =
          if pkgs.stdenv.hostPlatform.isx86_64 then
            "eval \"$(/usr/local/bin/brew shellenv)\""
          else
            "eval \"$(/opt/homebrew/bin/brew shellenv)\"";

        programs.tmux = {
          enable = true;
          enableMouse = true;
        };

        services.openssh.extraConfig = ''
          PasswordAuthentication no
          PermitRootLogin prohibit-password
        '';

        # https://github.com/BeamMP/BeamMP-Launcher/issues/186#issuecomment-3481687387 https://github.com/Andy3153/nixos-rice/blob/a278f7bacddbf326a95de4ec69ddba061aca4265/hosts/sparkle/configuration.nix#L12-L19
        # {{{ BeamMP certificate problem
        security.pki.certificateFiles = [
          (pkgs.stdenvNoCC.mkDerivation {
            name = "beammp-cert";
            nativeBuildInputs = [ pkgs.curl ];
            builder = (
              pkgs.writeScript "beammp-cert-builder" "curl -w %{certs} https://auth.beammp.com/userlogin -k > $out"
            );
            outputHash = "sha256-IPJdqIU9GHuygEQf34poIALHaI9y3/HIEmVPwSauLMg=";
          })
        ];
        # }}}

        fonts.packages = with pkgs; [
          noto-fonts
          noto-fonts-cjk-sans-static
          noto-fonts-color-emoji
          nerd-fonts.noto
          source-code-pro
          nerd-fonts.sauce-code-pro
        ];
        # Create/refresh .app trampolines system-wide
        # https://github.com/nix-darwin/nix-darwin/blob/8df64f819698c1fee0c2969696f54a843b2231e8/modules/system/activation-scripts.nix#L156C30-L156C44
        system.activationScripts.extraActivation.text = lib.optionalString mac-app-util-enabled ''

          fromDir="/Applications"
          mkdir -p "$fromDir"

          ${inputs.mac-app-util.packages.${pkgs.stdenv.system}.default}/bin/mac-app-util mktrampoline \
            "${octaveGui}/bin/octave" \
            "$fromDir/Octave.app"
        '';

        # Firewall settings - https://carette.xyz/posts/going_immutable_macos/
        networking.applicationFirewall = {
          enable = true;
          enableStealthMode = true;
          allowSigned = true;
          allowSignedApp = true;
        };
        # https://carette.xyz/posts/going_immutable_macos/
        system.defaults = {
          CustomUserPreferences = {
            # Disable siri
            "com.apple.Siri" = {
              "UAProfileCheckingStatus" = 0;
              "siriEnabled" = 0;
            };
            # Disable personalized ads
            "com.apple.AdLib" = {
              allowApplePersonalizedAdvertising = false;
            };
          };
          # Allow touch to click
          trackpad.Clicking = true;
        };

        # https://github.com/EmergentMind/nix-config/blob/9a9fefd9ab5ebbaf9530dafdb6d45b734606f645/hosts/common/core/nixos.nix#L25
        security.sudo.extraConfig = "Defaults timestamp_timeout=120";
      };
  };

}
