{ config, pkgs, ... }:

# Battery/AC power profiles, lid, USB wake, hibernate.
{
  services.power-profiles-daemon.enable = true;

  # Use a service rather than running the D-Bus client inside udev: udev kills
  # whatever a RUN+= leaves behind, and the client needs the daemon up first.
  # Udev is the only trigger ("add" is the boot-time coldplug), so no target
  # waits on this or on power-profiles-daemon, which nothing else wants at boot.
  services.udev.extraRules = ''
    # External USB must not wake from sleep (the xHCI controllers below). The
    # built-in keyboard is PS/2 (i8042) and wakes independently.
    ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:00:14.0|0000:00:0d.0", ATTR{power/wakeup}="disabled"
    SUBSYSTEM=="power_supply", ACTION=="add|change", ENV{POWER_SUPPLY_ONLINE}=="[01]", RUN+="${pkgs.systemd}/bin/systemctl --no-block restart power-profile-auto.service"
  '';
  systemd.services.power-profile-auto = {
    description = "Select power profile for the current power source";
    requires = [ "power-profiles-daemon.service" ];
    after = [ "power-profiles-daemon.service" ];
    unitConfig.StartLimitIntervalSec = 0;
    serviceConfig.Type = "oneshot";
    script = ''
      profile=power-saver
      for online in /sys/class/power_supply/*/online; do
        if [[ -r "$online" && "$(< "$online")" == 1 ]]; then
          profile=performance
          break
        fi
      done
      ${config.services.power-profiles-daemon.package}/bin/powerprofilesctl set "$profile"
    '';
  };

  services.logind.settings.Login = {
    HandleLidSwitch = "suspend-then-hibernate";
    # Also sleep with a dock/external monitor; logind otherwise ignores the lid.
    HandleLidSwitchDocked = "suspend-then-hibernate";
    HandlePowerKey = "poweroff";
  };

  # Hibernate into the btrfs swapfile. resume_offset comes from
  # `btrfs inspect-internal map-swapfile -r /swap/swapfile` and must be
  # updated whenever the swapfile is recreated (e.g. a size change).
  boot.resumeDevice = config.machine.rootDevice;
  boot.kernelParams = [ "resume_offset=6386453" ];

  systemd.sleep.settings.Sleep.HibernateDelaySec = "1h";
}
