# Hand-written from the Arch install's lspci/lsblk (Ryzen 5 1600, RTX 3070 Ti,
# 1 TB NVMe). Regenerate with `nixos-generate-config --show-hardware-config`
# after installing and keep the fileSystems below if they match.
{ config, lib, modulesPath, ... }:

{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot.initrd.availableKernelModules = [ "nvme" "xhci_pci" "ahci" "usbhid" "usb_storage" "sd_mod" ];
  boot.kernelModules = [ "kvm-amd" ];

  # Install layout (non-destructive for data): nvme0n1p2 (old Arch root, 98G)
  # is reformatted as btrfs labelled "stolerful" with @root/@nix; nvme0n1p3,
  # the existing 672G ext4 /home (553G of data, same UID 1000), is mounted
  # as-is. nvme0n1p1 = existing ESP; p4/p5 (Windows) untouched.
  fileSystems."/" = {
    device = "/dev/disk/by-label/stolerful";
    fsType = "btrfs";
    options = [ "subvol=@root" "compress=zstd" "noatime" ];
  };
  fileSystems."/nix" = {
    device = "/dev/disk/by-label/stolerful";
    fsType = "btrfs";
    options = [ "subvol=@nix" "compress=zstd" "noatime" ];
  };
  fileSystems."/home" = {
    device = "/dev/disk/by-uuid/5b2c243d-b2b5-4d6f-9490-5fada830f604";
    fsType = "ext4";
    options = [ "noatime" ];
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/5C08-492E";
    fsType = "vfat";
    options = [ "fmask=0077" "dmask=0077" ];
  };

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
