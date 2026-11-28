# Hand-written from the Arch install's lspci/lsblk (Ryzen 5 1600, RTX 3070 Ti,
# 1 TB NVMe). Regenerate with `nixos-generate-config --show-hardware-config`
# after installing and keep the fileSystems below if they match.
{ config, lib, modulesPath, ... }:

{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot.initrd.availableKernelModules = [ "nvme" "xhci_pci" "ahci" "usbhid" "usb_storage" "sd_mod" ];
  boot.kernelModules = [ "kvm-amd" ];

  # Install layout: the old Arch partitions (p2 root + p3 home) merged into
  # one btrfs partition labelled "stolerful", same subvolume scheme as the
  # laptop. nvme0n1p1 = existing ESP; p4/p5 (Windows) untouched.
  fileSystems."/" = {
    device = "/dev/disk/by-label/stolerful";
    fsType = "btrfs";
    options = [ "subvol=@root" "compress=zstd" "noatime" ];
  };
  fileSystems."/home" = {
    device = "/dev/disk/by-label/stolerful";
    fsType = "btrfs";
    options = [ "subvol=@home" "compress=zstd" "noatime" ];
  };
  fileSystems."/nix" = {
    device = "/dev/disk/by-label/stolerful";
    fsType = "btrfs";
    options = [ "subvol=@nix" "compress=zstd" "noatime" ];
  };
  fileSystems."/.snapshots" = {
    device = "/dev/disk/by-label/stolerful";
    fsType = "btrfs";
    options = [ "subvol=@snapshots" "compress=zstd" "noatime" ];
  };
  fileSystems."/swap" = {
    device = "/dev/disk/by-label/stolerful";
    fsType = "btrfs";
    options = [ "subvol=@swap" "noatime" ];
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/5C08-492E";
    fsType = "vfat";
    options = [ "fmask=0077" "dmask=0077" ];
  };

  # No hibernate here; this backs zram when a model load overshoots 16G RAM.
  swapDevices = [ { device = "/swap/swapfile"; size = 16 * 1024; } ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
