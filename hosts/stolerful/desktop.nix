{ pkgs, ... }:

# `stolerful`: the laptop's desktop on the rig. Still boots headless
# (server.nix); `desktop-on` / `desktop-off` start and stop SDDM.
{
  imports = [ ../../modules/system/desktop.nix ];

  environment.systemPackages = [
    (pkgs.writeShellScriptBin "desktop-on" "exec sudo systemctl start display-manager.service")
    (pkgs.writeShellScriptBin "desktop-off" "exec sudo systemctl stop display-manager.service")
  ];

  # niri on NVIDIA otherwise keeps a large pool of freed VRAM it never returns —
  # VRAM the models want. From niri's wiki (docs/wiki/Nvidia.md).
  environment.etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text = builtins.toJSON {
    rules = [{
      pattern = { feature = "procname"; matches = "niri"; };
      profile = "Limit Free Buffer Pool On Wayland Compositors";
    }];
    profiles = [{
      name = "Limit Free Buffer Pool On Wayland Compositors";
      settings = [{ key = "GLVidHeapReuseRatio"; value = 0; }];
    }];
  };
}
