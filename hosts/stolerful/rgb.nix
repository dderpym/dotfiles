{ config, pkgs, ... }:

# Lights off: MSI B350 Tomahawk (Super-I/O "MSI-RGB") + ASUS RTX 3070 Ti
# (Aura over the NVIDIA i2c bus). The OpenRGB server owns the devices; the
# oneshot below tells it "off" at boot and again after every resume, since
# some controllers come back from S3 in their default rainbow.
{
  services.hardware.openrgb = {
    enable = true;
    motherboard = "amd";
  };

  systemd.services.rgb-off = {
    description = "Turn all RGB lighting off";
    after = [ "openrgb.service" "post-resume.target" ];
    requires = [ "openrgb.service" ];
    wantedBy = [ "multi-user.target" "post-resume.target" ];
    path = [ config.services.hardware.openrgb.package ];
    serviceConfig.Type = "oneshot";
    script = ''
      # the server needs a few seconds to scan the i2c/Super-I/O buses
      for _ in $(seq 30); do
        [[ -n $(openrgb --list-devices 2>/dev/null | grep -E '^[0-9]+:') ]] && break
        sleep 1
      done
      openrgb --list-devices 2>/dev/null | grep -E '^[0-9]+:' || echo "no RGB devices detected"
      # black everywhere, then "off" where a device has that mode
      openrgb --mode static --color 000000 || true
      openrgb --mode off || true
    '';
  };
}
