{ config, lib, pkgs, ... }:

# GPU utilisation rather than "a CUDA process exists": idle servers hold a
# CUDA context. `systemd-inhibit --what=sleep <job>` also keeps it awake.
let
  cfg = config.services.autoSuspend;
  ports = lib.concatStringsSep " or " (
    map (p: "sport = :${toString p}") cfg.ports
    ++ map (r: "( sport >= :${toString r.from} and sport <= :${toString r.to} )") cfg.portRanges
  );
  portDesc = lib.concatStringsSep "," (
    map toString cfg.ports ++ map (r: "${toString r.from}-${toString r.to}") cfg.portRanges
  );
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
    portRanges = lib.mkOption {
      type = lib.types.listOf (lib.types.submodule {
        options.from = lib.mkOption { type = lib.types.port; };
        options.to = lib.mkOption { type = lib.types.port; };
      });
      default = [ ];
      example = [ { from = 3000; to = 3999; } ];
      description = "Like `ports`, as inclusive ranges (same shape as networking.firewall.allowedTCPPortRanges).";
    };
    gpuBusyPercent = lib.mkOption {
      type = lib.types.ints.between 0 100;
      default = 10;
      description = "Peak NVIDIA GPU utilisation (sampled over ~5 s) above which the machine counts as busy.";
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
      path = with pkgs; [ iproute2 systemd coreutils gawk "/run/current-system/sw" ];
      serviceConfig = {
        Type = "oneshot";
        RuntimeDirectory = "auto-suspend";
        RuntimeDirectoryPreserve = true;
      };
      script = ''
        stamp=/run/auto-suspend/idle-since
        busy() { [[ -e $stamp ]] && echo "busy: $1"; rm -f "$stamp"; exit 0; }

        [[ -n $(ss -Htn state established '( ${ports} )') ]] && busy "connection on ${portDesc}"
        if command -v nvidia-smi >/dev/null; then
          peak=0
          for _ in 1 2 3 4 5; do
            u=$(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | sort -n | tail -1)
            (( ''${u:-0} > peak )) && peak=''${u:-0}
            sleep 1
          done
          (( peak > ${toString cfg.gpuBusyPercent} )) && busy "GPU at ''${peak}%"
        fi
        awk -v max=${cfg.maxLoad} '{ exit !($1 > max) }' /proc/loadavg && busy "load $(cut -d' ' -f1 /proc/loadavg)"
        systemctl -q is-active display-manager.service && busy "desktop running"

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
