{ ... }: {
  nixpkgs.overlays = [
    (final: prev: {
      # The wrapper package links every file to the unwrapped one, including the symlinks that give
      # frameworks their structure, which stops mac-apps.nix from signing the app.
      prismlauncher = final.runCommand prev.prismlauncher.name { inherit (prev.prismlauncher) meta; } ''
        cp -r ${prev.prismlauncher} $out
        frameworks=Applications/PrismLauncher.app/Contents/Frameworks
        chmod -R u+w $out/Applications
        rm -r $out/$frameworks
        cp -r ${final.prismlauncher-unwrapped}/$frameworks $out/$frameworks
      '';
    })
  ];
}
