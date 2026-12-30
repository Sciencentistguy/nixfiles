{
  pkgs,
  flakePkgs,
  ...
}:
let
  # KWin turns the cursor into a crosshair and reports the window that gets clicked
  setClickedWindowState = args: ''
    local uuid
    uuid=$(${pkgs.kdePackages.qttools}/bin/qdbus org.kde.KWin /KWin queryWindowInfo | sed -n 's/^uuid: //p')
    [[ -n $uuid ]] || return 1
    ${pkgs.kdotool}/bin/kdotool windowstate ${args} "$uuid"
  '';

  toggle-hdr = pkgs.writeShellApplication {
    name = "toggle-hdr";
    runtimeInputs = [ pkgs.kdePackages.libkscreen ];
    text = ''
      lg=DP-3
      kscreen-doctor "output.$lg.hdrAndWcg.toggle"
    '';
  };

  toggle-hdr-shortcut = pkgs.makeDesktopItem {
    name = "toggle-hdr";
    desktopName = "Toggle HDR";
    exec = "${toggle-hdr}/bin/toggle-hdr";
    icon = "video-display";
    destination = "/share/kglobalaccel";
    extraConfig.X-KDE-Shortcuts = "Meta+H";
  };
in
{
  services.desktopManager.plasma6.enable = true;
  services.displayManager.plasma-login-manager.enable = true;

  # plasmashell can hang on logout, holding up shutdown for its default 40s stop timeout.
  systemd.user.services.plasma-plasmashell = {
    overrideStrategy = "asDropin";
    enableDefaultPath = false;
    serviceConfig.TimeoutStopSec = 5;
  };

  environment.variables.NIXOS_OZONE_WL = "1"; # run Electron/Chromium apps natively on Wayland

  systemd.targets.sleep.enable = false;
  systemd.targets.suspend.enable = false;
  systemd.targets.hibernate.enable = false;
  systemd.targets.hybrid-sleep.enable = false;

  environment.systemPackages = [
    flakePkgs.apple-cursor-theme
    toggle-hdr
    toggle-hdr-shortcut
  ];

  # Session restore is off and Discover can't update a Nix system; both also race KWin at login
  home-manager.users.jamie.xdg.dataFile."kwin/scripts/restoreorminimise".source =
    ./restore-or-minimise;

  home-manager.users.jamie.zsh.functions = {
    borderless = setClickedWindowState "--add NO_BORDER";
    borderless-undo = setClickedWindowState "--remove NO_BORDER";
    imgpaste = ''
      ${pkgs.wl-clipboard}/bin/wl-paste --type image/png >"$1"
    '';
  };

  home-manager.users.jamie.xdg.configFile = builtins.listToAttrs (
    map
      (name: {
        name = "autostart/${name}.desktop";
        value.text = ''
          [Desktop Entry]
          Type=Application
          Name=${name}
          Hidden=true
        '';
      })
      [
        "org.kde.discover.notifier"
        "org.kde.plasma-fallback-session-restore"
      ]
  );
}
