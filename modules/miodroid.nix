{ den, lib, ... }:
{
  den.aspects.miodroid = {
    description = "Miodroid Android container (rootless)";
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
        _include = args._include or (import ../nixos/include.nix args);
      in
      with _include;
      {
        imports = [
          inputs.mio.nixosModules.miodroid
        ];

        virtualisation.miodroid-rootless = {
          enable = true;
          enableForAllNormalUsers = true;
        };

        # Forward the Home Manager module
        home-manager.sharedModules = [
          inputs.mio.homeModules.miodroid
        ];
      };

    provides.to-users =
      { ... }:
      {
        homeManager.programs.miodroid-rootless.enable = true;
      };
  };
}
