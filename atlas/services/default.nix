{...}: {
  imports = [
    ./awair
    ./backup
    ./borg.nix
    ./docker.nix
    #./gitea.nix
    ./jellyfin.nix
    ./minecraft.nix
    ./plex.nix
    ./prometheus.nix
    ./syncthing.nix
    ./telegraf.nix
  ];
}
