{ config, pkgs, ... }:

let
  catLock = pkgs.runCommand "pinentry-cat-lock.png" { nativeBuildInputs = [ pkgs.librsvg ]; } ''
    rsvg-convert -w 128 -h 128 ${../../assets/pinentry/cat-lock.svg} > $out
  '';
  # Only UI resources/labels change; keep upstream's secret handling untouched.
  pinentry = pkgs.pinentry-qt.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      cp ${catLock} qt/icons/pinentry.png
      substituteInPlace qt/pinentrydialog.cpp \
        --replace-fail '_ok->setText(txt);' '_ok->setText(QStringLiteral("✓ ") + txt);' \
        --replace-fail '_cancel->setText(txt);' '_cancel->setText(QStringLiteral("× ") + txt);' \
        --replace-fail 'mShowHideButton = new QPushButton{this};' 'mShowHideButton = new QPushButton{this}; mShowHideButton->setFixedWidth(40);'
    '';
  });
in
{
  # The Catppuccin module themes GTK icons only; Nemo also needs a GTK theme.
  gtk = {
    enable = true;
    gtk4.theme = config.gtk.theme;
    theme = {
      name = "catppuccin-${config.catppuccin.flavor}-${config.catppuccin.accent}-standard";
      package = pkgs.catppuccin-gtk.override {
        variant = config.catppuccin.flavor;
        accents = [ config.catppuccin.accent ];
      };
    };
  };

  # Keep other Qt apps on upstream Catppuccin; pinentry gets roomier flat controls.
  catppuccin.kvantum.apply = false;
  qt = {
    enable = true;
    style = {
      name = "kvantum";
      # Pinentry uses Qt6; avoid pulling in a second, Qt5 theme stack.
      package = pkgs.qt6Packages.qtstyleplugin-kvantum;
    };
    kvantum = {
      enable = true;
      settings = {
        General.theme = "catppuccin-${config.catppuccin.flavor}-${config.catppuccin.accent}";
        Applications.Pinentry = [ "pinentry" "pinentry-qt" ];
      };
    };
  };

  xdg.configFile."Kvantum/Pinentry/Pinentry.kvconfig".source = ../../assets/pinentry/Pinentry.kvconfig;
  xdg.configFile."Kvantum/Pinentry/Pinentry.svg".source = ../../assets/pinentry/Pinentry.svg;

  catppuccin.cursors = {
    enable = true;
    flavor = "mocha";
    accent = "blue";
  };

  # Themed Qt pinentry; headless hosts keep gpg.nix's curses default.
  services.gpg-agent.pinentry.package = pinentry;

  # ssh (incl. git under lazygit, which has no tty) prompts via the themed
  # pinentry; AddKeysToAgent then keeps the key unlocked for the session.
  # environment.d only reaches the graphical session, not ssh logins here.
  systemd.user.sessionVariables = {
    SSH_ASKPASS_REQUIRE = "prefer";
    # ssh-askpass protocol -> pinentry's Assuan protocol. Host-key questions
    # become a confirm dialog; pinentry percent-escapes only %, CR, LF in
    # D lines (%25 decoded last).
    SSH_ASKPASS = "${pkgs.writeShellScript "pinentry-askpass" ''
      pin=${pinentry}/bin/pinentry-qt
      desc=''${1//%/%25}; desc=''${desc//$'\n'/%0A}
      case "$1" in
        *"(yes/no"*)
          printf 'SETTITLE SSH\nSETDESC %s\nCONFIRM\nBYE\n' "$desc" | $pin | ${pkgs.gnugrep}/bin/grep -q '^ERR' && echo no || echo yes ;;
        *)
          printf 'SETTITLE SSH\nSETDESC %s\nSETPROMPT Passphrase:\nGETPIN\nBYE\n' "$desc" \
            | $pin | ${pkgs.gnused}/bin/sed -n 's/^D //; T; s/%0D/\r/g; s/%0A/\n/g; s/%25/%/g; p' ;;
      esac
    ''}";
  };
}
