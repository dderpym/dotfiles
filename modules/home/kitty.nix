{ ... }:

{
  # Copies kitty's terminfo to the remote; needs kitty, so desktop-only.
  programs.bash.shellAliases.ssh = "kitten ssh";

  programs.kitty = {
    enable = true;
    shellIntegration = {
      enableBashIntegration = true;
      mode = "enabled";
    };
    keybindings = {
      "shift+enter" = "send_text all \\x1b\\r";
    };
    settings = {
      confirm_os_window_close = -1;
    };
  };
}
