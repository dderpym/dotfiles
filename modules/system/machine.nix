{ config, lib, ... }:

# Machine-specific values shared between modules. Read as config.machine here
# and as osConfig.machine from home-manager modules.
{
  options.machine = {
    rootDevice = lib.mkOption {
      type = lib.types.str;
      description = "Root filesystem device; also the hibernate resume target.";
    };
    keyboardEvent = lib.mkOption {
      type = lib.types.str;
      description = "Keyboard evdev node (noctalia bongocat).";
    };
    backlight = lib.mkOption {
      type = lib.types.str;
      description = "Backlight name under /sys/class/backlight (autobright).";
    };
    idleSuspend = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Let the desktop shell suspend the machine when idle. Off on servers.";
    };
  };

  config.machine.rootDevice = config.fileSystems."/".device;
}
