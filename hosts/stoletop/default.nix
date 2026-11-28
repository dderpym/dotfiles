{ inputs, pkgs, ... }:

# Framework 13 Pro laptop.
{
  imports = [
    ./hardware-configuration.nix
    ./encryption.nix
    ./secure-boot.nix
    ./power.nix
    inputs.nixos-hardware.nixosModules.framework-intel-core-ultra-series3

    ../../modules/system/machine.nix
    ../../modules/system/hardware.nix
    ../../modules/system/boot.nix
    ../../modules/system/nix.nix
    ../../modules/system/networking.nix
    ../../modules/system/locale.nix
    ../../modules/system/apps.nix
    ../../modules/system/virtualisation.nix
    ../../modules/system/desktop.nix
    ../../modules/home/default.nix
  ];

  networking.hostName = "stoletop";

  # Panther Lake benefits from newer hardware support; follow stable, not LTS.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  machine = {
    keyboardEvent = "/dev/input/by-path/platform-i8042-serio-0-event-kbd";
    backlight = "intel_backlight";
  };

  hardware.bluetooth.enable = true;

  # fprintd itself is enabled by the nixos-hardware Framework profile.
  # Noctalia drives fprintd directly for lockscreen fingerprint auth; keep its
  # password PAM path from trying to claim the same reader first.
  security.pam.services.login.fprintAuth = false;
  security.pam.services.sudo.rules.auth.fprintd.settings.timeout = 10;

  # Ambient-light-sensor backlight.
  home-manager.users.stoler.imports = [ ../../modules/home/autobright.nix ];

  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = [ "/" "/mnt/media" ];
  };

  # First NixOS version installed on this machine. Do NOT change this after
  # the initial install, even when upgrading NixOS releases — see
  # https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.11"; # Did you read the comment?
}
