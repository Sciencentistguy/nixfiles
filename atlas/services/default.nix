{...}: {
  imports = [
    ./alloy.nix
    ./awair
    ./backup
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
