# Hide Plasma's yearly "Donate to KDE" notification (den.aspects.kde-no-donate).
#
# Since Plasma 6.2 the once-a-year donation request is an on-by-default KDED
# module named `donationmessage`, added by
# https://invent.kde.org/plasma/plasma-workspace/-/merge_requests/4490
# Upstream explicitly supports turning it off "using the normal means of
# disabling KDED modules", see "Asking for donations in Plasma":
# https://pointieststick.com/2024/08/28/asking-for-donations-in-plasma/
#
# KDED (kded6 still reads `kded5rc`) takes the per-module autoload flag from
# `[Module-<plugin id>] autoload`, see kded(8) and KDE/kded src/kded.cpp:
# https://invent.kde.org/frameworks/kded/-/blob/master/src/kded.cpp
#
# Writing it to /etc/xdg/kded5rc sets the distro-wide default for every user.
# KConfig cascades the user's ~/.config/kded5rc over it, so per-user choices in
# System Settings -> Background Services still win, and the user config file
# stays writable by kded itself.
{ den, ... }:
{
  den.aspects.kde-no-donate = {
    description = "KDE Plasma: disable the yearly Donate to KDE notification (KDED donationmessage)";
    nixos =
      { config, lib, ... }:
      lib.mkIf config.services.desktopManager.plasma6.enable {
        environment.etc."xdg/kded5rc".text = ''
          [Module-donationmessage]
          autoload=false
        '';
      };
  };
}
