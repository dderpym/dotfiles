{ config, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./rgb.nix

    ../../modules/system/machine.nix
    ../../modules/system/hardware.nix
    ../../modules/system/boot.nix
    ../../modules/system/nix.nix
    ../../modules/system/networking.nix
    ../../modules/system/locale.nix
    ../../modules/system/apps.nix
    ../../modules/system/virtualisation.nix
    ../../modules/system/server.nix
    ../../modules/system/auto-suspend.nix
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

  # Asleep unless used; stoler-server (LAN gateway) wakes it with a magic
  # packet on demand (~/.local/bin/wake-stolerful there). Add service
  # ports (e.g. ComfyUI) to autoSuspend.ports as they appear.
  networking.interfaces.enp35s0.wakeOnLan.enable = true;
  # The chipset's USB 3.1 xHCI (behind GPP bridge 00:01.3, shared with the
  # NIC) fires PME the instant S3 starts: "Wakeup pending. Abort CPU freeze",
  # IRQ 27. Nothing is plugged into it (the keyboard is on the CPU's xHCI,
  # 27:00.3), so it must not wake; the NIC behind the same bridge still does.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:03:00.0", ATTR{power/wakeup}="disabled"
  '';
  services.autoSuspend = {
    enable = true;
    idleMinutes = 15;
  };

  machine.keyboardEvent = "/dev/input/by-id/usb-Logitech_Mechanical_keyboard_Logitech_Mechanical_keyboard_KG511U00000A-event-kbd";

  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = [ "/" ];
  };

  # First NixOS version installed on this machine. Do NOT change after install.
  system.stateVersion = "26.05";
}
