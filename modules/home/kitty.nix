{ ... }:

{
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
