{ ... }:

# Hardware-agnostic basics: sudo, zram. Audio/input/removable media live in
# desktop.nix.
{
  # Echo * while typing the sudo password. Sudoers-level, so it doesn't touch
  # the PAM/fprintd stack.
  security.sudo.extraConfig = "Defaults pwfeedback";

  # Enable modern zram-generator
  services.zram-generator.enable = true;
  services.zram-generator.settings = {
    zram0 = {
      "zram-size" = "ram / 2";
      "compression-algorithm" = "zstd";
      "swap-priority" = 5;
    };
  };

  boot.kernel.sysctl = {
    "vm.swappiness" = 100;
  };
}
