{ config, pkgs, ... }:

# GPU + board RGB header off at boot and after resume. The board's red
# accent LEDs aren't software-controllable.
{
  services.hardware.openrgb = {
    enable = true;
    motherboard = "amd";
  };

  systemd.services.rgb-off = {
    description = "Turn all RGB lighting off";
    # suspend.target is reached after resume (26.05 dropped post-resume.target).
    after = [ "openrgb.service" "suspend.target" ];
    requires = [ "openrgb.service" ];
    wantedBy = [ "multi-user.target" "suspend.target" ];
    path = [ config.services.hardware.openrgb.package ];
    serviceConfig.Type = "oneshot";
    script = ''
      count() { openrgb --list-devices 2>/dev/null | grep -cE '^[0-9]+:' || true; }
      # Devices appear one bus at a time; wait for the count to settle.
      last=-1 stable=0
      for _ in $(seq 40); do
        n=$(count)
        if (( n > 0 && n == last )); then (( ++stable >= 3 )) && break; else stable=0; fi
        last=$n
        sleep 1
      done
      openrgb --list-devices 2>/dev/null | grep -E '^[0-9]+:' || { echo "no RGB devices detected"; exit 0; }
      # The MSI controller has no Off mode, only Direct.
      for (( i = 0; i < last; i++ )); do
        openrgb --device "$i" --mode off 2>/dev/null \
          || openrgb --device "$i" --mode direct --color 000000 2>/dev/null \
          || openrgb --device "$i" --mode static --color 000000 \
          || echo "device $i: could not turn off"
      done
    '';
  };
}
