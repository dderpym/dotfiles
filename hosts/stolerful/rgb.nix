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
      count() { openrgb --list-devices 2>/dev/null | grep -cE '^[0-9]+:' || true; }
      # The server finds devices one bus at a time (GPU i2c first, Super-I/O
      # later); wait until the count holds for 3 s.
      last=-1 stable=0
      for _ in $(seq 40); do
        n=$(count)
        if (( n > 0 && n == last )); then (( ++stable >= 3 )) && break; else stable=0; fi
        last=$n
        sleep 1
      done
      openrgb --list-devices 2>/dev/null | grep -E '^[0-9]+:' || { echo "no RGB devices detected"; exit 0; }
      # Per device: "Off" mode where it exists (ASUS GPU), else black in
      # Direct (MSI Super-I/O only has Direct) or Static.
      for (( i = 0; i < last; i++ )); do
        openrgb --device "$i" --mode off 2>/dev/null \
          || openrgb --device "$i" --mode direct --color 000000 2>/dev/null \
          || openrgb --device "$i" --mode static --color 000000 \
          || echo "device $i: could not turn off"
      done
    '';
  };
}
