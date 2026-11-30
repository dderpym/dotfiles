{ lib, ... }:

# Always-on headless box reached over SSH/Tailscale.
{
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };
  users.users.stoler.openssh.authorizedKeys.keys = [
    "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQCE81M/5xjc7RN1TZ2FbtEacfzQfDZhMZKoDUL0zL/FXrI8Emws0hf9qXBnxSM8JOmNjldlymy+h+/1uBWP6zC117aVxqgT0CNtca3K37GTy7jc3CwtMTVRfMzNKAXZlhiWoMXK3XJ0IKa5FbK+BvTTeCqZKa11wymHdQEzoO/zIgzZLaOOHsqId7WlefRKJHYpgEgc1kBVrsk0Sk6b/oEnOUtKGKd0RKHDh/TfcTcFAkIaJMfPbjDtfMpW0RLmmP8zOAwVRKfeOmRCpW+++5ri9TQSldd3Iubh/367vrz8QzHjdpG10IDWVcKd93h9GtfQ/+TwuAsmDpAeA18B4uInchzaifPCO6JX+F3Stna6lgxSxFbyCQtoi2Be+9umHuki3OIxUeUonpvvIqfMTHltGmdCexBGSnwhS9ILqH4kvG9ileriy93gAhevlze05eN6CP9xUEWhNDMpAUKcp5BZtWmQoJw7QET6wRyE2QXjVbDF6dBVXgs/fLxHY5ghFB0= stoler@stoletop"
  ];

  # Lets `nixos-rebuild --target-host` from another host copy unsigned closures.
  nix.settings.trusted-users = [ "stoler" ];

  # Boot headless even when a display manager is installed (graphical-desktop
  # sets graphical.target); the desktop is started on demand.
  systemd.defaultUnit = lib.mkForce "multi-user.target";

  # A suspended server drops SSH; noctalia must not idle-suspend it.
  machine.idleSuspend = false;
}
