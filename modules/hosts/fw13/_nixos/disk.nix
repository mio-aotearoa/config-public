# sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko/latest -- --mode mount  ~/Documents/config/modules/hosts/fw13/_nixos/disk.nix
# NOTE: CONSIDER --root-mountpoint IF THE SYSTEM HAS SOMETHING UNDER /mnt
{ lib, ... }:
{
  disko.devices = {
    disk = {
      razer = {
        type = "disk";
        device = "/dev/somewhere"; # DETAILS REMOVED
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              size = "2000M";
              type = "EF00";
              priority = 1;
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            bSwap = {
              size = "256G";
              priority = 2;
              content = {
                type = "swap";
                discardPolicy = "both"; # it is fine for our use cases to expose some information that might reduce security of encrypted swap
                randomEncryption = true;
              };
            };
            aZfs = {
              size = "100%";
              priority = 3;
              content = {
                type = "zfs";
                pool = "razer";
              };
            };
          };
        };
      };
    };
    zpool = {
      razer = {
        type = "zpool";
        rootFsOptions = {
          acltype = "posixacl";
          dnodesize = "auto";
          xattr = "sa";
          normalization = "formD";
          compression = "zstd";
          atime = "off";
          "com.sun:auto-snapshot" = "false";
          canmount = "off";
          copies = "3";
        };
        postCreateHook = "zfs list -t snapshot -H -o name | grep -E '^razer@blank$' || zfs snapshot razer@blank";
        options.ashift = "12";
        options.autotrim = "on";
        datasets = {
          # DETAILS REMOVED
          nixos = {
            type = "zfs_fs";
            options = {
              copies = "1";
              mountpoint = "none";
              canmount = "off";
            };
          };
          "nixos/local" = {
            type = "zfs_fs";
            options = {
              mountpoint = "none";
              canmount = "off";
            };
          };
          "nixos/safe" = {
            type = "zfs_fs";
            options = {
              mountpoint = "none";
              canmount = "off";
            };
          };
          "nixos/local/ephemeral" = {
            type = "zfs_fs";
            mountpoint = "/";
            options = {
              mountpoint = "legacy";
              canmount = "noauto";
              # https://wiki.archlinux.org/title/ZFS - see /tmp
              sync = "disabled";
            };
            postCreateHook = ''
              zfs snapshot razer/nixos/local/ephemeral@blank
            '';
          };
          "nixos/local/gnu" = {
            type = "zfs_fs";
            mountpoint = "/gnu";
            options = {
              atime = "off";
              canmount = "noauto";
              mountpoint = "legacy";
            };
          };
          "nixos/local/nix" = {
            type = "zfs_fs";
            mountpoint = "/nix";
            options = {
              atime = "off";
              canmount = "noauto";
              mountpoint = "legacy";
            };
          };
          "nixos/local/varcache" = {
            type = "zfs_fs";
            mountpoint = "/var/cache";
            options = {
              mountpoint = "legacy";
              canmount = "noauto";
            };
          };
          "nixos/local/varlog" = {
            type = "zfs_fs";
            mountpoint = "/var/log";
            options = {
              mountpoint = "legacy";
              canmount = "noauto";
              "com.sun:auto-snapshot" = "true";
            };
          };
          "nixos/safe/home" = {
            type = "zfs_fs";
            mountpoint = "/home";
            options = {
              mountpoint = "legacy";
              canmount = "noauto";
              "com.sun:auto-snapshot" = "true";
            };
          };
          "nixos/safe/persistent" = {
            type = "zfs_fs";
            mountpoint = "/persistent";
            options = {
              mountpoint = "legacy";
              canmount = "noauto";
              "com.sun:auto-snapshot" = "true";
            };
          };
          "nixos/safe/encrypted" = {
            type = "zfs_fs";
            options = {
              mountpoint = "/home";
              canmount = "off";
              "com.sun:auto-snapshot" = "true";
            };
          };
          "nixos/safe/encrypted/user" = {
            type = "zfs_fs";
            options = {
              encryption = "aes-256-gcm";
              keyformat = "passphrase";
              canmount = "on";
            };
          };
          # DETAILS REMOVED
        };
      };
    };
  };
}
