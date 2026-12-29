{ den, ... }: {
  den.aspects.overlays = {
    os =
      args@{
        config,
        inputs,
        lib,
        pkgs,
        ...
      }:
      {
        nixpkgs.overlays = [
        ];
      };
    nixos =
      args@{
        config,
        inputs,
        lib,
        pkgs,
        system,
        ...
      }:
      let
        _include = (args._include or import ../nixos/include.nix args);
      in
      with _include;
      {
        programs.darling.package = inputs.mio.legacyPackages."${system}".patched.darling;
        nixpkgs.overlays = [
          inputs.nur.overlays.default
          #inputs.copyparty.overlays.default
          #inputs.android-nixpkgs.overlays.default
          inputs.nix-vscode-extensions.overlays.default
          #inputs.emacs-overlay.overlays.package
          (
            final: prev:
            let
              mio = inputs.mio.legacyPackages."${system}";
            in
            {
              inherit (mio) wireguird miodroid;
              inherit (mio.patched)
                vscodium
                grub2
                # starship
                sniffnet
                xfce4-terminal
                android-translation-layer
                stuntrally
                diffoscope
                mission-center
                disktree
                handbrake
                prusa-slicer
                mesh-llm
                aseprite
                binwalk
                interactive-html-bom
                inkscape-with-extensions
                ;
              inherit (pkgs-pin2) libreoffice-qt-stable libreoffice-stable;
            }
            // lib.optionalAttrs prev.stdenv.hostPlatform.isAarch64 {
              inherit (pkgs-stable) atuin;
            }
            // lib.optionalAttrs cudaOrRocmSupport {
              # build failed/depdendency build failed with cuda
              inherit (pkgs-simple)
                ffmpeg-full
                krita
                gimp
                blender
                jadx
                ;
              inherit (pkgs-simple) freecad handbrake; # no binary cache with cuda and no binary cache with rocm
              inherit (pkgs-simple) firefox-esr firefox-esr-unwrapped;
            }
            // {
              inherit (mio.patched)
                handbrake
                ;
            }
          )
          inputs.chaotic.overlays.default
          inputs.mac-style-plymouth.overlays.default
          inputs.nix-bwrapper.overlays.default
          inputs.nix-webapps.overlays.lib
        ];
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
        nixpkgs.overlays = [
          #inputs.chaotic.overlays.cache-friendly
          inputs.darwin-emacs.overlays.emacs
          #inputs.emacs-overlay.overlays.package
          inputs.nur.overlays.default
          inputs.nix-vscode-extensions.overlays.default
          (
            final: prev:
            let
              mio = inputs.mio.legacyPackages."${pkgs.stdenv.hostPlatform.system}";
            in
            {
              inherit (mio.patched)
                vscodium
                # starship
                trayscale
                comaps
                evince
                famistudio
                krita
                calibre
                gimp
                kicad
                freecad
                libreoffice
                xpipe
                prusa-slicer
                nixd
                photocraft
                remmina
                inkscape-with-extensions
                ;
              inherit (pkgs-pin9) blender octaveFull;
            }
          )
        ];
      };
  };
}
