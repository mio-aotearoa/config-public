{
  config,
  inputs,
  lib,
  pkgs,
  osConfig ? config,
  ...
}@args:
let
  inherit (lib) licenses;
  infuse = (import ./infuse.nix { inherit lib; }).v1.infuse;
  customize = import ./customize.nix args;
  nixpkgsConfig = osConfig.nixpkgs.config or config.nixpkgs.config or { };
  librewolfPkgs =
    if pkgs.stdenv.hostPlatform.isLinux then
      import inputs.nixpkgs {
        config = nixpkgsConfig // {
          cudaSupport = false;
          rocmSupport = false;
        };
        system = pkgs.stdenv.hostPlatform.system;
        overlays = [
          inputs.nur.overlays.default
          # librewolf-bin-unwrapped is missing enableAddonSigning/enableAddonSideload
          # that wrapper.nix requires when nixExtensions are passed (added in nixpkgs
          # for librewolf-unwrapped but not yet for the -bin variant). Patch them in
          # so declarative extensions work with librewolf-bin.
          (_final: prev: {
            librewolf-bin-unwrapped = prev.librewolf-bin-unwrapped.overrideAttrs (_: {
              enableAddonSigning = false;
              enableAddonSideload = true;
            });
          })
        ];
      }
    else
      pkgs;

  librewolf = import ./librewolf.nix {
    inherit
      config
      inputs
      lib
      pkgs
      librewolfPkgs
      ;
  };
in
customize
// rec {
  inherit infuse;
  allowUnfreeNonSourcePredicate =
    pkg:
    builtins.elem (lib.getName pkg) [
      "cura-appimage-tools-output"
      "cutefish-reef"
      "grok-build"
      "epic-games-launcher"
      "tabby-terminal"
      "flatlaf"
      "postgresql-jdbc"
      "com_kohlschutter_junixsocket_junixsocket-native-common"
      "lmstudio-bionic"
      "skate3recomp"
      "chatgpt-primary-runtime"
      "reaper"
      "firefox-esr-140-bin-unwrapped"
      "libnvvm"
      "cccl"
      "dumpifs"
      "faac"
      "discord-unwrapped"
      "chatgpt"
      "wechat-universal-bwrap"
      "qq_bwrap"
      "qq"
      "virtualbox-extpack"
      "antigravity-ide"
      "vista-fonts-cht"
      "vista-fonts-chs"
      "bambu-studio"
      "aapt"
      "binaryninja-free"
      "corefonts"
      "vista-fonts"
      "bitwig-studio6"
      "steam"
      "steam-unwrapped"
      "nvidia-x11"
      "cloudflare-warp"
      "p7zip"
      "bilibili"
      "ventoy-gtk3"
      "obsidian"
      "discord"
      "vscode"
      "code"
      "gateway"
      "lmstudio"
      "android-studio-stable"
      "antigravity-cli"
      "nvidia-settings"
      "vscode-extension-ms-vscode-cpptools"
      "vscode-extension-github-copilot"
      "vscode-extension-ms-vscode-remote-vscode-remote-extensionpack"
      "vscode-extension-ms-vscode-remote-remote-wsl"
      "vscode-extension-ms-vscode-remote-remote-ssh"
      "davinci-resolve-studio"
      "vscode-extension-ms-vscode-remote-remote-ssh-edit"
      "vscode-extension-ms-vscode-remote-remote-containers"
      "vscode-extension-ms-vscode-remote-explorer"
      "steamdeck-hw-theme"
      "steam-jupiter-unwrapped"
      "mathematica-cuda"
      "mathematica"
      "wpsoffice"
      "gitbutler" # fsl11Mit
      "alienarena"
      "bombsquad"
      "zw3d"
      "cider-2"
      "widevine-cdm"
      "celeste64" # assets
      "github-copilot-cli"
      "vmware-workstation"
      "zoom"
      "google-chrome"
      "android-studio"
      "sublimetext4"
      "sublime-merge"
      "chromium" # when with widevine.
      "chromium-unwrapped" # when with widevine.
      "lightworks"
      "nvidia-cg-toolkit"
      "claude-code"
      "rpcs3"
      "cursor"
      "cursor-cli"
      "nvidia-kernel-modules"
      "wechat"
      # darwin only:
      "graalvm-oracle"
      "keka"
      "raycast"
      "jetbrains-toolbox"
      "idea"
      "clion"
      "gateway"
      "slack"
      # cuda:
      "libcublas"
      "libcufft"
      "libcurand"
      "libcusparse"
      "libnvjitlink"
      "cudnn"
      "libnpp"
      "libcusolver"
      "libcufile"
      "libcusparse_lt"
    ]
    || (
      lib.any (l: l == licenses.nvidiaCudaRedist || l == licenses.nvidiaCuda) (
        lib.toList (pkg.meta.license or [ ])
      )
      && lib.all (l: l == licenses.nvidiaCudaRedist || l == licenses.nvidiaCuda || l.free) (
        lib.toList (pkg.meta.license or [ ])
      )
    )
  /*
    || lib.hasPrefix "cuda-" (lib.getName pkg)
    || lib.hasPrefix "cuda_" (lib.getName pkg)
    || (
      (config.nixpkgs.config.cudaSupport or false)
      && builtins.elem (lib.getName pkg) [
        "blender"
      ]
    )
  */
  ;
  allowUnfreePredicate =
    pkg:
    allowUnfreeNonSourcePredicate pkg
    # unfree but source code available:
    || builtins.elem (lib.getName pkg) [
      "art-standalone"
      "bionic-translation"
      "aseprite"
    ]
    || lib.hasPrefix "libretro-" (lib.getName pkg);
  allowNonSourcePredicate =
    let
      depsFiles = [
        "${inputs.nixpkgs}/pkgs/by-name/ry/ryubing/deps.json"
        "${inputs.nixpkgs}/pkgs/by-name/do/downkyicore/deps.json"
        "${inputs.nixpkgs}/pkgs/by-name/ms/msbuild/deps.json"
        "${inputs.nixpkgs}/pkgs/by-name/ro/roslyn/deps.json"
        "${inputs.nixpkgs}/pkgs/by-name/ce/celeste64/deps.json"
        "${inputs.nixpkgs}/pkgs/by-name/pi/pinta/deps.json"
        "${inputs.nixpkgs}/pkgs/by-name/di/discordchatexporter-desktop/deps.json"
        "${inputs.nixpkgs}/pkgs/by-name/of/officecli/deps.json"
        "${inputs.nixpkgs}/pkgs/by-name/da/dafny/deps.json"
        "${inputs.mio}/by-name/re/resortcompiled/translator-deps.json"
        # inputs.nur.legacyPackages."${pkgs.stdenv.hostPlatform.system}".repo-sources.mio
        #"${inputs.mio}/by-name/di/discordchatexporter-desktop_patched/deps.json"
      ];
      allowed = [
        "launchy"
        "proton-cachyos"
        "proton-ge-custom"
        "libwebrtc"
        "kiwix-apple"
        "vscodium"
        "chatbox"
        "src_binding"
        "brave-origin"
        "google-fonts"
        "Jan"
        "jan"
        "mill"
        "tensorboard"
        "rayburst"
        "librusty_v8"
        "dotnet-sdk"
        "koreader"
        "flutter-wrapped"
        "flutter"
        "dart"
        "pdfium-binaries"
        "sqlcipher_flutter_libs"
        "libreoffice" # dependencies are binaryBytecode
        "gradle"
        "ant"
        "zotero"
        "maven"
        "wine-wow"
        "wine-wow64"
        "onlyoffice-desktopeditors"
        "closure-compiler"
        "cef-binary"
        "waveterm"
        "sbt"
        "graalvm-ce"
        "isabelle"
        "bun"
        "ghidra" # deps
        "spotube"
        "bifrost-unwrapped" # deps
        "bifrost" # deps
        "fresh" # librusty_v8.a
        "msbuild"
        "jabref" # deps
        "jbang"
        "plezy" # deps
        "rigsofrods-bin"
        "virtualbox"
        "virtualbox-modules"
        "librewolf-bin"
        "librewolf-bin-unwrapped"
        "source" # plezy
        "splayer-next"
        "tor-browser"
        "librewolf" # librewolf-bin
        "antlr"
        "jadx"
        "kaleido"
        "pyspark"
        "py4j"
        # darwin only:
        "bib2gls"
        "arara" # binaryBytecode
        "swt"
        "zulu-ca-jdk"
        "electron"
        "rectangle"
        "localsend"
        "mousecape"
        "ice-bar"
        "iina"
        "maccy"
        "vlc-bin-arm64"
        "whisky"
        "stats"
        "libreoffice-bin"
        "losslesscut"
        # for bootstrapping only:
        "go"
        "cargo-bootstrap"
        "rustc-bootstrap-wrapper"
        "rustc-bootstrap"
        "ghc-binary"
        "temurin-bin"
      ]
      ++ lib.lists.flatten (
        map (deps: map (x: x.pname) (builtins.fromJSON (builtins.readFile deps))) depsFiles
      )
      ++ lib.optionals (pkgs.stdenv.hostPlatform.isx86_64 && pkgs.stdenv.hostPlatform.isDarwin) [
        "dotnet-runtime"
        "aspnetcore-runtime"
        "vlc-bin-intel64"
      ];
      allowed_toLower = map lib.toLower allowed;
    in
    pkg:
    allowUnfreeNonSourcePredicate pkg
    || builtins.elem (lib.toLower (lib.getName pkg)) allowed_toLower
    || lib.any (x: lib.hasPrefix x (lib.toLower (lib.getName pkg))) allowed_toLower
    || lib.all (p: p.isSource || p == lib.sourceTypes.binaryBytecode) (
      lib.toList pkg.meta.sourceProvenance
    )
    # https://discourse.nixos.org/t/whats-the-use-case-for-allowunfreepredicate-and-friends/30468/6
    || lib.all (p: p.isSource || p == lib.sourceTypes.binaryFirmware) (
      lib.toList pkg.meta.sourceProvenance
    )
    || lib.hasPrefix "Microsoft." (lib.getName pkg)
    || (lib.hasPrefix "runtime." (lib.getName pkg) && lib.hasInfix "Microsoft." (lib.getName pkg))
    || lib.hasPrefix "VBoxGuestAdditions_" (lib.getName pkg);

  inherit (librewolf)
    firefoxAddonAsNixExtension
    librewolf_extension_packages
    librewolf_nix_extensions
    librewolf_declarative_extension_args_for
    librewolf_declarative_extension_args
    librewolf_customize_prefs
    ;

  # Shared toolchain packages used across NixOS + nix-darwin configs.
  #
  # NixOS and macOS-specific include files may extend/override this attrset.
  progs = rec {
    vscodium = pkgs.vscodium;

    nodejs = pkgs.nodejs_latest;
    nodejs-slim = pkgs.nodejs-slim_latest;

    jdk = pkgs.jdk25;
    jre = jdk;
    jdk_headless = jdk;

    pnpm = pkgs.pnpm;
    pnpm_9 = pkgs.pnpm_9.override { nodejs = nodejs; };
    yarn-berry = pkgs.yarn-berry.override { nodejs = nodejs; };

    antlr = pkgs.antlr.override { jre = jre; };

    bifrost =
      if config.hidpi then
        infuse pkgs.nur.repos.mio.bifrost {
          __output.env.GDK_SCALE.__assign = "2";
        }
      else
        pkgs.nur.repos.mio.bifrost;
    openssh =
      if config.mio_openssh_hpn then
        lib.hiPrio (pkgs.nur.repos.mio.openssh_hpn)
      else
        lib.hiPrio pkgs.openssh_hpn;
    git = pkgs.git.override { inherit openssh; };
    librewolf' = librewolf.package;
    telegram =
      if config.compile_gram then
        (
          if pkgs.stdenv.hostPlatform.isDarwin then
            pkgs.nur.repos.mio.telegram-desktop_patched
          else
            pkgs.nur.repos.mio.telegram-desktop_patched
        )
      else
        pkgs.telegram-desktop;
    materialgram =
      if config.compile_gram then
        (
          if pkgs.stdenv.hostPlatform.isDarwin then
            pkgs.nur.repos.mio.materialgram_patched
          else
            pkgs.nur.repos.mio.materialgram_patched
        )
      else
        pkgs.materialgram;
    inkscape =
      with pkgs;
      # https://github.com/Chaddai/nixpkgs/blob/f73d4f0ad010966973bc81f51705cef63683c2f2/doc/packages/inkscape.section.md?plain=1#L18
      (inkscape-with-extensions.override {
        inkscapeExtensions = with pkgs.inkscape-extensions; [ inkstitch ];
      });
  };

  hasAntigravityFor =
    cfg:
    builtins.any (
      p: builtins.match ".*antigravity.*" (lib.getName p) != null
    ) cfg.environment.systemPackages;
  hasCursorFor =
    cfg:
    builtins.any (
      p: builtins.match ".*cursor.*" (lib.getName p) != null
    ) cfg.environment.systemPackages;
  isLix = pkg: pkg != null && lib.hasPrefix "lix" (lib.getName pkg);
  isLixFor =
    cfg: isLix (if (cfg.iets.classic.enable or false) then cfg.iets.classic.nix else cfg.nix.package);

  # based on https://github.com/NixOS/nixpkgs/blob/d407951447dcd00442e97087bf374aad70c04cea/pkgs/top-level/unixtools.nix#L31-L70 singleBinary
  singleBinary =
    let
      inherit (pkgs) stdenv runCommand;
      inherit (lib)
        getBin
        getOutput
        platforms
        ;
    in
    cmd: provider:
    let
      bin = "${getBin provider}/bin/${cmd}";
      manDir = "${getOutput "man" provider}/share/man";
    in
    runCommand "${cmd}-${provider.name}"
      {
        meta = {
          mainProgram = cmd;
          priority = 10;
          platforms = platforms.${stdenv.hostPlatform.parsed.kernel.name} or platforms.all;
        };
        inherit (provider) version pname;
        passthru = {
          inherit provider;
        };
        preferLocalBuild = true;
      }
      ''
        if ! [ -x ${bin} ]; then
          echo Cannot find command ${cmd}
          exit 1
        fi

        mkdir -p $out/bin
        ln -s ${bin} $out/bin/${cmd}

        if [ -d ${manDir} ]; then
          manpages=($(cd ${manDir} ; find . -name '${cmd}*'))
          for manpage in "''${manpages[@]}"; do
            mkdir -p $out/share/man/$(dirname $manpage)
            ln -s ${manDir}/$manpage $out/share/man/$manpage
          done
        fi
      '';
}
