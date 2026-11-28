{ ... }:

{
  # Preserve unmanaged files on first activation; existing backups are not overwritten.
  home-manager.backupFileExtension = "before-home-manager";

  users.users.stoler = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "docker" "input" "libvirtd" "gamemode" ];
  };

  # CLI environment only; desktop.nix (and hosts) add their HM modules.
  home-manager.users.stoler = { inputs, ... }: {
    imports = [
      inputs.catppuccin.homeModules.catppuccin
      inputs.flyline-hm.homeManagerModules.flyline
      ./catppuccin.nix
      ./packages.nix
      ./gpg.nix
      ./git.nix
      ./ssh.nix
      ./neovim.nix
      ./shell.nix
      ./starship.nix
      ./tmux.nix
      ./pi.nix
      ./claude.nix
    ];

    home.stateVersion = "25.11";

    programs.home-manager.enable = true;
  };
}
