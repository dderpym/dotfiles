{ pkgs, ... }:

# The niri/noctalia desktop. Shared by every host that imports it, so desktop
# changes land everywhere at once. Hosts set machine.keyboardEvent.
{
  imports = [ ./display.nix ];

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.fira-code
    nerd-fonts.droid-sans-mono
  ];

  programs.firefox.enable = true;
  programs.chromium.enable = true;
  programs.gamemode.enable = true;
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
  };

  environment.systemPackages = [
    # pactl — volume/mute keys (client for the system-managed pipewire-pulse)
    pkgs.pulseaudio
  ];

  services.libinput.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # noctalia's battery widget reads it; inert without a battery.
  services.upower.enable = true;

  services.udisks2.enable = true;
  services.gvfs.enable = true;

  home-manager.users.stoler = { inputs, ... }: {
    imports = [
      inputs.niri-flake.homeModules.config
      ../home/gui-theme.nix
      ../home/desktop-packages.nix
      ../home/kitty.nix
      ../home/niri.nix
      ../home/noctalia.nix
      ../home/mimeapps.nix
      ../home/nemo.nix
    ];
  };
}
