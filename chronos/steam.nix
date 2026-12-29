{ pkgs, ... }: {
  programs.steam = {
    enable = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };
  environment.systemPackages = [
    (pkgs.heroic.override {
      extraPkgs = pkgs: [
        pkgs.gamescope
        pkgs.gamemode
      ];
    })
    pkgs.r2modman
  ];
  programs.gamemode.enable = true;
  programs.gamescope.enable = true;
}
