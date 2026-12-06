{ den, ... }:
let
  # nix-darwin Harmonia service module (options + launchd daemons). Formerly mac/modules/harmonia.nix.
  harmoniaDarwinModule =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      cfg = config.services.harmonia;
      cacheCfg = cfg.cache;
      daemonCfg = cfg.daemon;

      format = pkgs.formats.toml { };

      cacheConfigFile = format.generate "harmonia.toml" cacheCfg.settings;

      daemonConfigFile = format.generate "harmonia-daemon.toml" {
        socket_path = daemonCfg.socketPath;
        store_dir = daemonCfg.storeDir;
        db_path = daemonCfg.dbPath;
        log_level = daemonCfg.logLevel;
      };

      # nix-darwin may start these jobs before it has mounted /nix. Start
      # /bin/sh first, then exec the store-backed process once /nix/store exists.
      waitForNixStore =
        programArgs:
        [
          "/bin/sh"
          "-c"
          ''
            until [ -d /nix/store ]; do
              /bin/sleep 1
            done
            exec "$@"
          ''
          "wait-for-nix-store"
        ]
        ++ programArgs;
    in
    {
      options.services.harmonia = {
        package = lib.mkPackageOption pkgs "harmonia" { };

        cache = {
          enable = lib.mkEnableOption "Harmonia: Nix binary cache written in Rust";

          signKeyPaths = lib.mkOption {
            type = lib.types.listOf lib.types.path;
            default = [ ];
            description = "Paths to signing keys used for signing the binary cache.";
          };

          settings = lib.mkOption {
            inherit (format) type;
            default = { };
            description = "Harmonia cache TOML settings.";
          };
        };

        daemon = {
          enable = lib.mkEnableOption "Harmonia daemon: Nix daemon protocol implementation";

          socketPath = lib.mkOption {
            type = lib.types.str;
            default = "/var/run/harmonia-daemon/socket";
          };

          storeDir = lib.mkOption {
            type = lib.types.str;
            default = "/nix/store";
          };

          dbPath = lib.mkOption {
            type = lib.types.str;
            default = "/nix/var/nix/db/db.sqlite";
          };

          logLevel = lib.mkOption {
            type = lib.types.str;
            default = "info";
          };
        };
      };

      config = lib.mkMerge [
        (lib.mkIf cacheCfg.enable {
          services.harmonia.cache.settings = builtins.mapAttrs (_: lib.mkDefault) {
            bind = "[::]:5000";
            workers = 4;
            max_connection_rate = 256;
            priority = 50;
          };

          # Recover a failed or stuck Harmonia launchd job:
          # sudo launchctl bootout system/org.nixos.harmonia && sudo launchctl bootstrap system /Library/LaunchDaemons/org.nixos.harmonia.plist
          launchd.daemons.harmonia = {
            path = [
              config.nix.package
              "/run/current-system/sw/bin"
              "/nix/var/nix/profiles/default/bin"
            ];

            environment = {
              CONFIG_FILE = "${cacheConfigFile}";
              SIGN_KEY_PATHS = lib.concatStringsSep " " cacheCfg.signKeyPaths;
              HOME = "/tmp";
              RUST_LOG = "info";
            };

            serviceConfig = {
              Label = "org.nixos.harmonia";
              ProgramArguments = waitForNixStore [ (lib.getExe cfg.package) ];

              KeepAlive = true;
              RunAtLoad = true;
              ThrottleInterval = 5;

              StandardOutPath = "/var/log/harmonia.out.log";
              StandardErrorPath = "/var/log/harmonia.err.log";

              WorkingDirectory = "/tmp";
              Umask = 18; # 0022 decimal
            };
          };
        })

        (lib.mkIf daemonCfg.enable {
          launchd.daemons.harmonia-daemon = {
            path = [
              config.nix.package
              "/run/current-system/sw/bin"
              "/nix/var/nix/profiles/default/bin"
            ];

            environment = {
              RUST_LOG = daemonCfg.logLevel;
              RUST_BACKTRACE = "1";
              HARMONIA_DAEMON_CONFIG = "${daemonConfigFile}";
              HOME = "/tmp";
            };

            serviceConfig = {
              Label = "org.nixos.harmonia-daemon";
              ProgramArguments = waitForNixStore [
                (lib.getExe' cfg.package "harmonia-daemon")
              ];

              KeepAlive = true;
              RunAtLoad = true;
              ThrottleInterval = 5;

              StandardOutPath = "/var/log/harmonia-daemon.out.log";
              StandardErrorPath = "/var/log/harmonia-daemon.err.log";

              WorkingDirectory = "/tmp";
              Umask = 18; # 0022 decimal
            };
          };
        })
      ];
    };
in
{
  den.aspects.harmonia_module_definition = {
    description = "Harmonia binary cache nix-darwin service module (options + launchd)";
    darwin = {
      imports = [ harmoniaDarwinModule ];
    };
  };
}
