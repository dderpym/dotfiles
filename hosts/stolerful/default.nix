{ config, pkgs, ... }:

let
  # stoler-server's key can only start a stack by name.
  stackStart = pkgs.writeShellScript "stack-start" ''
    name=$SSH_ORIGINAL_COMMAND
    [[ $name =~ ^[a-z0-9-]+$ && -f ~/stacks/$name/compose.yaml ]] || { echo "no such stack" >&2; exit 1; }
    exec ${config.virtualisation.docker.package}/bin/docker compose --project-directory ~/stacks/$name up -d --wait --quiet-pull
  '';
in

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
    ../../modules/system/container-idle-stop.nix
    ../../modules/home/default.nix
  ];

  networking.hostName = "stolerful";

  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 10; # 1G ESP shared with Windows
  };

  # Default kernel, not _latest: the NVIDIA driver lags new kernels.
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.graphics.enable = true;
  hardware.nvidia = {
    open = true;
    modesetting.enable = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
    # Keeps the headless GPU in P8 between jobs.
    nvidiaPersistenced = true;
    powerManagement.enable = true;
  };
  hardware.nvidia-container-toolkit.enable = true;

  # App stacks live in ~/stacks/*/compose.yaml on the rig, not here. Ones
  # serving other machines use 3000-3999, open only to stoler-server.
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp -s 192.168.1.11 --dport 3000:3999 -j nixos-fw-accept
  '';
  services.containerIdleStop.enable = true;
  users.users.stoler.openssh.authorizedKeys.keys = [
    ''from="192.168.1.11",restrict,command="${stackStart}" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIcrOPVRVjlK3lyHl36axE0mqzvcTHDdtzPQbOqs7DXO stoler-server stack-start''
  ];

  # cudaSupport only adds the driver runpath so btop finds libnvidia-ml.
  home-manager.users.stoler = { pkgs, ... }: {
    programs.btop.package = pkgs.btop.override { cudaSupport = true; };
    programs.btop.settings.shown_boxes = "cpu mem net proc gpu0";
  };

  # stoler-server wakes it (~/.local/bin/wake-stolerful there).
  networking.interfaces.enp35s0.wakeOnLan.enable = true;
  # PCIe port 00:01.3 storms spurious PME interrupts that abort every S3
  # entry. WoL still works: it wakes through ACPI, not native PME.
  boot.kernelParams = [ "pcie_ports=compat" ];
  services.autoSuspend = {
    enable = true;
    idleMinutes = 15;
    portRanges = [ { from = 3000; to = 3999; } ];
  };

  machine.keyboardEvent = "/dev/input/by-id/usb-Logitech_Mechanical_keyboard_Logitech_Mechanical_keyboard_KG511U00000A-event-kbd";

  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = [ "/" ];
  };

  system.stateVersion = "26.05";
}
