{...}: {
  imports = [
    ./alloy.nix
    ./backup
    ./docker.nix
    #./gitea.nix
    ./minecraft.nix
    ./plex.nix
    ./syncthing.nix
    ./telegraf.nix
  ];
}
