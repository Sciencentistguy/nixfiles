{ pkgs, ... }: {
  imports = [
    ./alt-tab.nix
    ./audacity.nix
    ./filesystems
    ./gpg.nix
    ./homebrew.nix
    ./kitty.nix
    ./mac-apps.nix
    ./macos-packages.nix
    ./networking.nix
    ./nix.nix
    ./pam.nix
    ./prismlauncher.nix
  ];

  environment.shells = with pkgs; [
    bashInteractive
    zsh
  ];

  environment.systemPackages = with pkgs; [
    vim
  ];

  programs.bash.enable = true;
  programs.zsh.enable = true; # default shell on catalina

  users.users.root = {
    name = "root";
    home = "/var/root";
  };

  users.users.jamie = {
    name = "jamie";
    home = "/Users/jamie";
  };

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 4;
  system.primaryUser = "jamie";

  ids.gids.nixbld = 350;
}
