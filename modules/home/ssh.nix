{ config, lib, pkgs, ... }:

{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "*" = {
        ForwardAgent = false;
        HashKnownHosts = true;
        StrictHostKeyChecking = "ask";
        # Plain ssh-agent instead of gpg-agent: gpg-agent persists every
        # ssh-add'ed key to ~/.gnupg forever; ssh-agent keeps them in memory.
        # Pin the socket even when a desktop sets SSH_AUTH_SOCK.
        IdentityAgent = "\${XDG_RUNTIME_DIR}/${config.services.ssh-agent.socket}";
        AddKeysToAgent = "yes";
      };
      "austin-1" = {
        HostName = "34.173.193.187";
        User = "ubuntu";
        Port = 22;
      };
      "calsol" = {
        HostName = "44.244.120.30";
        User = "ec2-user";
        Port = 22;
      };
      # Reached over Tailscale (MagicDNS); public SSH is firewalled off.
      "birdwax" = {
        User = "ubuntu";
      };
      "ostrichwax" = {
        User = "ubuntu";
      };
      # AI rig, asleep when idle. Goes through stoler-server (LAN), which
      # wakes it first (hosts/stoler-server/wake-stolerful).
      "stolerful" = {
        HostName = "192.168.1.12";
        ProxyCommand = "ssh stoler-server '~/.local/bin/wake-stolerful && exec nc %h %p'";
      };
      "github.com" = {
        HostName = "github.com";
        User = "git";
        IdentityFile = "~/.ssh/id_rsa";
        IdentitiesOnly = true;
      };
    };
  };

  services.ssh-agent.enable = true;

  home.activation.sshDirectory = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${pkgs.coreutils}/bin/install -d -m700 ${lib.escapeShellArg "${config.home.homeDirectory}/.ssh"}
  '';
}
