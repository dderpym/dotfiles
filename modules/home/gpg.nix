{ lib, pkgs, ... }:

{
  programs.gpg = {
    enable = true;
  };

  services.gpg-agent = {
    enable = true;
    # Overridden by gui-theme.nix on desktops. (pinentry-all would default to
    # GTK2, which our Catppuccin theme does not cover.)
    pinentry.package = lib.mkDefault pkgs.pinentry-curses;
    enableExtraSocket = true;
  };
}
