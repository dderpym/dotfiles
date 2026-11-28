{ config, ... }:

{
  imports = [
    ./hardware-configuration.nix

    ../../modules/system/machine.nix
    ../../modules/system/hardware.nix
    ../../modules/system/boot.nix
    ../../modules/system/nix.nix
    ../../modules/system/networking.nix
    ../../modules/system/locale.nix
    ../../modules/system/apps.nix
    ../../modules/system/virtualisation.nix
    ../../modules/system/server.nix
    ../../modules/home/default.nix
  ];

  networking.hostName = "stolerful";

  # Plain systemd-boot (no Secure Boot here); it also lists Windows from the
  # shared ESP. Hold space at boot for the menu (timeout 0, boot.nix).
  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 10; # 1G ESP shared with Windows
  };

  # NVIDIA proprietary userspace with the open kernel module (Ampere supports
  # it; NVIDIA's recommendation for Turing+). videoDrivers selects the driver
  # even without X. Default kernel, not _latest: the driver lags new kernels.
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.graphics.enable = true;
  hardware.nvidia = {
    open = true;
    modesetting.enable = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
    # Headless power win: keeps the GPU initialised in P8 between CUDA jobs
    # instead of tearing down/reinitialising with no client attached.
    nvidiaPersistenced = true;
    # Save VRAM across suspend so a WoL wake resumes cleanly.
    powerManagement.enable = true;
  };
  # GPU in containers: `docker run --device nvidia.com/gpu=all ...` (CDI).
  hardware.nvidia-container-toolkit.enable = true;

  # Wake the box from suspend/off with a magic packet from the LAN.
  networking.interfaces.enp35s0.wakeOnLan.enable = true;

  machine.keyboardEvent = "/dev/input/by-id/usb-Logitech_Mechanical_keyboard_Logitech_Mechanical_keyboard_KG511U00000A-event-kbd";

  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = [ "/" ];
  };

  # First NixOS version installed on this machine. Do NOT change after install.
  system.stateVersion = "26.05";
}
