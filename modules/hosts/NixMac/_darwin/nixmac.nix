{
  lib,
  self,
  config,
  inputs,
  pkgs,
  ...
}:
{
  imports = [
    #../../../../mac/firstinstall.nix
  ];

  networking.hostName = "NixMac";

  nix.settings.auto-optimise-store = false;

  home-manager.users.user = (
    { ... }:
    {
      imports = [ ../../../../mac/home-user.nix ];
      programs.opam.enable = true;
      programs.opam.enableBashIntegration = true;
      programs.opam.enableZshIntegration = true;
      programs.opam.enableFishIntegration = true;
    }
  );
  home-manager.users.chester = ../../../../mac/chesteruser.nix;
  users.users.chester = {
    name = "chester";
    home = "/Users/chester";
  };
  # DETAILS REMOVED
  users.users.user = {
    name = "user";
    home = "/Users/user";
    uid = 501;
  };
  # DETAILS REMOVED
  users.users.root = {
    home = "/var/root";
    shell = "/bin/zsh";
  };

  security.pam.services.sudo_local.touchIdAuth = true;

  system.primaryUser = "user";

  environment.systemPackages = with pkgs; [
    #fdroidserver
    #sdkmanager # IT IS INSTALLING LINUX BINARY ON THE MAC
    supertuxkart
    nur.repos.mio.kate_patched
    nur.repos.mio.background-music
    xquartz
    xpipe
    #nur.repos.mio.knockknock
    inputs.mio.packages.${pkgs.stdenv.hostPlatform.system}.kanso-companionapp
  ];

  #homebrew.onActivation.cleanup = "uninstall"; # why do you put my other apps into trash bin...
  homebrew.taps = [ "xpipe-io/tap" ];
  homebrew.casks = [
    "impactor"
    "openmtp"
    #"background-music"
    #"xquartz"
    "switchresx"
    #"xpipe-io/tap/xpipe"
    "crossover"
    "cleanmymac-zh"
    "blockblock"
    #"lulu"
    #"knockknock"
    # Good Linux GUI packages:
    #"kate"
    # NOTE: SOME FONTS ARE INSTALLED FOR PRIMARY USER ONLY
    "font-sf-mono"
    "font-sf-pro"
    "font-sf-compact"
    "font-new-york"
  ];
  homebrew.brews = [
    #"repo"
    # aria2 compiling dependencies
    "autoconf"
    "automake"
    "libtool"
    "pkg-config"
    "cppunit"
    "sphinx-doc"
    "c-ares"
    "libssh2"
    "libxml2"
    "zlib"
    "sqlite3"
  ];

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 6;

  environment.variables.ANDROID_HOME = "/opt/android-sdk";

  # The platform the configuration will be used on.
  nixpkgs.hostPlatform = "aarch64-darwin";
}
