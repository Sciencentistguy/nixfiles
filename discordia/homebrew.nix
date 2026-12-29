{ pkgs, ... }: {
  homebrew.enable = true;
  homebrew.onActivation.autoUpdate = true;
  homebrew.onActivation.upgrade = true;
  homebrew.onActivation.cleanup = "uninstall";
  homebrew.global.brewfile = true;

  homebrew.masApps = {
    Bitwarden = 1352778147;
    Tailscale = 1475387142;
    WhatsApp = 310633997;
    "Windows App" = 1295203466;
  };

  homebrew.casks = [
    "discord"
    "firefox"
    "google-chrome"
    "google-drive"
    "makemkv"
    "musicbrainz-picard"
    "plexamp"
    "sonos"
    "spotify"
    "steam"
    "syncthing-app"
    "visual-studio-code"
    "vlc"
    "zulu"
    "zulu@17"
    "zulu@8"
  ];
}
