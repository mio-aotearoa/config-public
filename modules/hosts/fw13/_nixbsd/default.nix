{
  config,
  lib,
  pkgs,
  ...
}:
let
  pool = "razer";
in
{
  # Upstream NixBSD PAM assertion compatibility
  options.boot.zfs.enabled = lib.mkOption {
    type = lib.types.bool;
    default = config.boot.zfs.enable;
  };
  options.boot.zfs.enableUnstable = lib.mkOption {
    type = lib.types.bool;
    default = false;
  };

  config = {
    system.stateVersion = "25.11";

    nixpkgs.hostPlatform = "x86_64-freebsd";
    nixpkgs.config.allowUnsupportedSystem = true;
    nixpkgs.overlays = [
      (final: prev: {
        sdnotify-wrapper = prev.s6;
      })
    ];
    # Bootloader & Loader Configuration
    boot.loader.stand-freebsd.enable = true;
    boot.loader.stand-freebsd.configurationLimit = 10;
    boot.kernelEnvironment = {
      "kern.vty" = "vt";
      "hw.amdgpu.dc" = "1";
      "compat.linuxkpi.skb.mem_limit" = "1";
      "vfs.zfs.arc_max" = "${toString (70000 * 1024 * 1024)}";
      "kern.module_path" = "${config.system.moduleEnvironment}/kernel";
    };
    boot.extraModulePackages = [ pkgs.freebsd.iwlwifi-firmware ];
    nix.settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [ "@wheel" ];
    };

    # ZFS Storage (reusing pool "razer" from Linux setup)
    boot.zfs.enable = true;
    networking.hostName = "fw13";
    networking.hostId = builtins.substring 0 8 (
      builtins.hashString "sha256" config.networking.hostName
    );

    # Persistent Root (no ephemeral/impermanence)
    fileSystems."/" = {
      device = "${pool}/nixbsd/root";
      fsType = "zfs";
    };

    # Keep the store and /nix/var (database, profiles, GC roots) BSD-local.
    # Only the pool is shared with Linux, not the Nix installation.
    fileSystems."/nix" = {
      device = "${pool}/nixbsd/nix";
      fsType = "zfs";
      options = [ "noatime" ];
    };

    # Shared unencrypted home
    fileSystems."/home" = {
      device = "${pool}/nixos/safe/home";
      fsType = "zfs";
    };

    # Shared persistent dataset
    fileSystems."/persistent" = {
      device = "${pool}/nixos/safe/persistent";
      fsType = "zfs";
      options = [ "noatime" ];
    };

    # Shared EFI System Partition
    fileSystems."/boot" = {
      device = "/dev/gpt/ESP";
      fsType = "msdosfs";
    };

    # Shared encrypted home via PAM ZFS (unlocks ${pool}/nixos/safe/encrypted/${user} on login)
    security.pam.zfs.enable = true;
    security.pam.zfs.homes = "${pool}/nixos/safe/encrypted";

    services.zfs.trim.enable = true;

    # Framework Laptop 13 AMD Ryzen 7040 hardware drivers
    hardware.opengl = {
      enable = true;
      driSupport = true;
    };

    nixpkgs.config.allowUnfreePredicate =
      pkg: ((pkg.meta or { }).sourceProvenance or [ ]) == [ lib.sourceTypes.binaryFirmware ];

    # Framework Touchpad (PIXA)
    services.xserver.libinput = {
      enable = true;
      touchpad = {
        tapping = true;
        naturalScrolling = true;
        accelSpeed = "0.2";
      };
    };

    # Networking & Services
    networking.dhcpcd.wait = "background";

    # FreeBSD LinuxKPI drivers must load after the root filesystem is mounted.
    init.services.load-kmods = {
      description = "Load GPU, touchpad, thermal, and Wi-Fi kernel modules";
      dependencies = [ "FILESYSTEMS" ];
      before = [
        "create-wlan0"
        "dhcpcd"
        "NETWORKING"
      ];
      startType = "oneshot";
      path = [ pkgs.freebsd.kldload ];
      startCommand = [
        "${pkgs.runtimeShell}"
        "-c"
        ''
          for m in amdgpu snd_hda iichid amdtemp acpi_video if_iwlwifi; do
            kldload "$m" 2>/dev/null || true
          done
        ''
      ];
    };

    init.services.create-wlan0 = {
      description = "Create wlan0 on the Intel Wi-Fi device";
      dependencies = [ "load-kmods" ];
      before = [
        "wpa-supplicant"
        "dhcpcd"
        "NETWORKING"
      ];
      startType = "oneshot";
      path = [ pkgs.freebsd.ifconfig ];
      startCommand = [
        "${pkgs.runtimeShell}"
        "-c"
        "ifconfig wlan0 create wlandev iwlwifi0 2>/dev/null || true"
      ];
    };

    init.services.wpa-supplicant = {
      description = "Connect wlan0 to a Wi-Fi network";
      dependencies = [ "create-wlan0" ];
      before = [
        "dhcpcd"
        "NETWORKING"
      ];
      startType = "forking";
      pidFile = "/run/wpa_supplicant_wlan0.pid";
      startCommand = [
        "${pkgs.freebsd.wpa_supplicant}/bin/wpa_supplicant"
        "-B"
        "-D"
        "bsd"
        "-P"
        "/run/wpa_supplicant_wlan0.pid"
        "-i"
        "wlan0"
        "-c"
        "/persistent/etc/wpa_supplicant.conf"
      ];
    };

    services.sshd.enable = true;
    services.dbus.enable = true;

    services.xserver = {
      enable = true;
      displayManager.lightdm.enable = true;
      desktopManager.xfce.enable = true;
      exportConfiguration = true;
    };

    # Users
    users.mutableUsers = false;
    users.users.root = {
      shell = pkgs.fish;
      hashedPasswordFile = "/persistent/etc/pass-user-user";
    };
    users.users.user = {
      hashedPasswordFile = "/persistent/etc/pass-user-user";
      uid = 1001;
      isNormalUser = true;
      extraGroups = [
        "wheel"
        "video"
        "operator"
      ];
      shell = pkgs.fish;
    };
  };
}
