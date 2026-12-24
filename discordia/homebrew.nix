{pkgs, ...}: {
  homebrew.enable = true;
  homebrew.onActivation.autoUpdate = true;
  homebrew.onActivation.upgrade = true;
  homebrew.onActivation.cleanup = "uninstall";
  homebrew.global.brewfile = true;

  homebrew.masApps = {
    Keynote = 409183694;
    Numbers = 409203825;
    Pages = 409201541;
    Bitwarden = 1352778147;
    Tailscale = 1475387142;
    WhatsApp = 310633997;
    "Windows App" = 1295203466;
  };

  homebrew.casks = [
    "dimble"
    "discord"
    "disk-inventory-x"
    "firefox"
    "gitkraken"
    "google-chrome"
    "google-drive"
    "iterm2"
    "makemkv"
    "musicbrainz-picard"
    "plexamp"
    "sonos"
    "spotify"
    "steam"
    "syncthing-app"
    "utm"
    "visual-studio-code"
    "vlc"
    "zulu"
    "zulu@17"
    "zulu@8"
  ];
}
