{
  config,
  flakePkgs,
  inputs,
  pkgs,
  ...
}:
{
  imports = [
    inputs.unpublishedModules.nixosModules.vuescan

    ./hardware.nix

    ./audio.nix
    ./bootloader.nix
    ./coolercontrol.nix
    ./docker.nix
    ./filesystems.nix
    ./fonts.nix
    ./gpg.nix
    ./graphics.nix
    ./i18n.nix
    ./kernel.nix
    ./llama-cpp.nix
    ./memory.nix
    ./mouse.nix
    ./networking.nix
    ./nix.nix
    ./plasma
    ./remote-builder.nix
    ./sdr.nix
    ./steam.nix
    ./sudo.nix
    ./time.nix
    ./xone.nix
  ];

  programs.zsh.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.jamie = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "video"
      "render"
    ]; # Enable ‘sudo’ for the user.
    shell = pkgs.zsh;
  };

  # system-wide packages
  environment.systemPackages = [
    pkgs.vim
    flakePkgs.llm-agents.codex
  ];

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "22.05"; # Did you read the comment?
}
