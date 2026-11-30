{ config, lib, pkgs, ... }:

# Opt in with the label `idle-stop.minutes: "5"`. Disk writes and CPU count
# as busy too, so model downloads and engine builds aren't cut off.
let
  cfg = config.services.containerIdleStop;
in
{
  options.services.containerIdleStop = {
    enable = lib.mkEnableOption "stopping idle containers labelled idle-stop.minutes";
    gpuBusyPercent = lib.mkOption {
      type = lib.types.ints.between 0 100;
      default = 10;
      description = "NVIDIA GPU utilisation above which labelled containers count as busy.";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.container-idle-stop = {
      description = "Stop idle containers labelled idle-stop.minutes";
      path = with pkgs; [ systemd coreutils gawk config.virtualisation.docker.package "/run/current-system/sw" ];
      serviceConfig = {
        Type = "oneshot";
        RuntimeDirectory = "container-idle-stop";
        RuntimeDirectoryPreserve = true;
      };
      script = ''
        dir=/run/container-idle-stop
        # dockerd is socket-activated; don't start it just to find nothing.
        systemctl -q is-active docker.service || { rm -f "$dir"/*; exit 0; }

        gpu=0
        if command -v nvidia-smi >/dev/null; then
          gpu=$(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | sort -n | tail -1)
        fi
        now=$(date +%s)
        declare -A live

        while read -r id mins; do
          [[ $mins =~ ^[0-9]+$ ]] || continue
          started=$(date -d "$(docker inspect -f '{{.State.StartedAt}}' "$id")" +%s)
          key=$dir/$id-$started
          live[$key]=1
          cg=/sys/fs/cgroup/system.slice/docker-$id.scope
          w=$(awk '{ for (i = 2; i <= NF; i++) if (sub(/^wbytes=/, "", $i)) s += $i } END { print s + 0 }' "$cg/io.stat" 2>/dev/null || echo 0)
          c=$(awk '$1 == "usage_usec" { print $2 }' "$cg/cpu.stat" 2>/dev/null || echo 0)

          busy=0
          (( ''${gpu:-0} > ${toString cfg.gpuBusyPercent} )) && busy=1
          if [[ -e $key.io ]]; then
            read -r pw pc pt < "$key.io"
            (( w - pw > 1048576 )) && busy=1
            (( (c - pc) * 2 > (now - pt) * 1000000 )) && busy=1
          else
            busy=1   # first sight: baseline only
          fi
          echo "$w $c $now" > "$key.io"

          if (( busy )); then rm -f "$key.since"; continue; fi
          [[ -e $key.since ]] || echo "$now" > "$key.since"
          if (( now - $(< "$key.since") >= mins * 60 )); then
            echo "$(docker inspect -f '{{.Name}}' "$id" | cut -c2-) idle ''${mins}m; stopping"
            docker stop "$id" >/dev/null
          fi
        done < <(docker ps --no-trunc --filter label=idle-stop.minutes --format '{{.ID}} {{.Label "idle-stop.minutes"}}')

        for f in "$dir"/*; do
          [[ -e $f ]] || continue
          [[ -n ''${live[''${f%.*}]:-} ]] || rm -f "$f"
        done
      '';
    };

    systemd.timers.container-idle-stop = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "1min";
        OnUnitActiveSec = "1min";
      };
    };
  };
}
