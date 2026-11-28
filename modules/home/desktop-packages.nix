{ pkgs, unstable, ... }:

{
  home.packages = with pkgs; [
    unstable.noctalia
    wl-clipboard
    (import ../../pkgs/niri-shot.nix { inherit pkgs; })
    xwayland-satellite

    # File manager. Extensions are the Mint default set (emblems, fileroller,
    # python, folder-color-switcher); the last one pairs with the
    # catppuccin-papirus-folders package below for per-folder colours.
    nemo-with-extensions
    zathura
    (catppuccin-papirus-folders.override { flavor = "mocha"; accent = "blue"; })

    vesktop
    slack
    prismlauncher
    lutris

    wineWow64Packages.stable
    winetricks

    playerctl
    brightnessctl
    pavucontrol

    # noctalia's bongocat reads the keyboard through it
    evtest

    udiskie
  ];
}
