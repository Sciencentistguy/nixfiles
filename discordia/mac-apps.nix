{
  pkgs,
  config,
  ...
}: {
  environment.systemPackages = with pkgs; [
    alacritty
    alt-tab-macos
    kitty
    mpv
    rectangle
  ];

  system.activationScripts.applications.text = let
    env = pkgs.buildEnv {
      name = "system-applications";
      paths = config.environment.systemPackages;
      pathsToLink = ["/Applications"];
    };
  in
    pkgs.lib.mkForce ''
      # Set up applications.
      echo "setting up /Applications..." >&2

      rm -rf /Applications/Nix\ Apps
      mkdir -p /Applications/Nix\ Apps

      find ${env}/Applications -maxdepth 1 -type l -exec readlink '{}' + |
          while read -r src; do
            cp -aL "$src" /Applications/Nix\ Apps
          done

      # Ad-hoc signatures change with every build, which makes macOS forget the apps' privacy
      # permissions. A fixed identity keeps them.
      signingKeychain=/var/root/nix-apps-signing.keychain-db
      if [ -e "$signingKeychain" ]; then
        /usr/bin/security unlock-keychain -p nix-apps "$signingKeychain"
        for app in /Applications/Nix\ Apps/*.app; do
          /usr/bin/codesign --force --deep --preserve-metadata=entitlements,flags \
            --keychain "$signingKeychain" --sign "Nix Apps" "$app" ||
            echo "warning: could not sign $app" >&2
        done
      else
        echo "warning: not signing Nix apps: run discordia/create-signing-keychain.sh as root" >&2
      fi
    '';
}
