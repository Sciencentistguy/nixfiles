{ ... }: {
  imports = [
    ./alloy.nix
    ./backup
    #./gitea.nix
    ./minecraft.nix
    ./plex.nix
    ./telegraf.nix
  ];
}
