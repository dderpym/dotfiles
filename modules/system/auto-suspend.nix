{ config, lib, pkgs, ... }:

# Suspend after a stretch of idleness; something else (Wake-on-LAN from a
# gateway) wakes the machine. Busy = any of: established TCP connection on
# `ports`, a CUDA process, load above `maxLoad`, a running desktop, an
# in-progress nixos-upgrade. Sleep inhibitors are honoured, so
# `systemd-inhibit --what=sleep <long job>` keeps it awake.
let
  cfg = config.services.autoSuspend;
  ports = lib.concatMapStringsSep " or " (p: "sport = :${toString p}") cfg.ports;
in
{
  options.services.autoSuspend = {
    enable = lib.mkEnableOption "suspend-when-idle";
    idleMinutes = lib.mkOption {
      type = lib.types.ints.positive;
      default = 15;
      description = "Minutes of continuous idleness before suspending.";
    };
    ports = lib.mkOption {
      type = lib.types.listOf lib.types.port;
      default = [ 22 ];
      description = "Local TCP ports whose established connections count as activity.";
    };
    maxLoad = lib.mkOption {
      type = lib.types.str;
      default = "1.5";
      description = "1-minute load average above which the machine counts as busy.";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.auto-suspend = {
      description = "Suspend when idle";
      # nvidia-smi lives in the system profile when the NVIDIA driver is on.
      path = with pkgs; [ iproute2 systemd coreutils gawk "/run/current-system/sw" ];
      serviceConfig = {
        Type = "oneshot";
        RuntimeDirectory = "auto-suspend";
        RuntimeDirectoryPreserve = true;
      };
      script = ''
        stamp=/run/auto-suspend/idle-since
        busy() { [[ -e $stamp ]] && echo "busy: $1"; rm -f "$stamp"; exit 0; }

        [[ -n $(ss -Htn state established '( ${ports} )') ]] && busy "connection on ${toString cfg.ports}"
        if command -v nvidia-smi >/dev/null; then
          [[ -n $(nvidia-smi --query-compute-apps=pid --format=csv,noheader 2>/dev/null) ]] && busy "CUDA process"
        fi
        awk -v max=${cfg.maxLoad} '{ exit !($1 > max) }' /proc/loadavg && busy "load $(cut -d' ' -f1 /proc/loadavg)"
        systemctl -q is-active display-manager.service && busy "desktop running"
        systemctl -q is-active nixos-upgrade.service && busy "nixos-upgrade running"

        now=$(date +%s)
        [[ -e $stamp ]] || { echo "idle; suspending in ${toString cfg.idleMinutes}m unless busy"; echo "$now" > "$stamp"; }
        if (( now - $(< "$stamp") >= ${toString cfg.idleMinutes} * 60 )); then
          rm -f "$stamp"
          echo "idle for ${toString cfg.idleMinutes}m; suspending"
          systemctl suspend --check-inhibitors=yes || echo "suspend blocked (inhibitor?)"
        fi
      '';
    };

    systemd.timers.auto-suspend = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "5min";
        OnUnitActiveSec = "1min";
        AccuracySec = "10s";
      };
    };
  };
}
