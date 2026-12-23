{
  pkgs,
  config,
  ...
}: {
  environment.systemPackages = with pkgs; [
    alacritty
    alt-tab-macos
    audacity
    drawio
    kitty
    mpv
    prismlauncher
    qbittorrent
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
            # Frameworks cannot be signed unless the symlinks inside them survive.
            ${pkgs.rsync}/bin/rsync --archive --copy-unsafe-links "$src/" "/Applications/Nix Apps/$(basename "$src")"
          done

      # Ad-hoc signatures change with every build, which makes macOS forget the apps' privacy
      # permissions. A fixed identity keeps them.
      signingKeychain=/var/root/nix-apps-signing.keychain-db
      if [ -e "$signingKeychain" ]; then
        /usr/bin/security unlock-keychain -p nix-apps "$signingKeychain"
        for app in /Applications/Nix\ Apps/*.app; do
          # Vendor signatures are already stable, and carry entitlements that ours cannot.
          if /usr/bin/codesign -dvv "$app" 2>&1 | grep '^Authority=Developer ID Application' >/dev/null; then
            continue
          fi
          /usr/bin/codesign --force --deep --preserve-metadata=entitlements,flags \
            --keychain "$signingKeychain" --sign "Nix Apps" "$app" ||
            echo "warning: could not sign $app" >&2
        done

        # Launch Services pins apps that set LSEnvironment (kitty) to the code hash it first saw, which
        # may predate signing. macOS then refuses to launch them until they are registered again.
        launchctl asuser "$(id -u -- ${config.system.primaryUser})" \
          sudo --user=${config.system.primaryUser} -- \
          /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
          -f /Applications/Nix\ Apps/*.app ||
          echo "warning: could not register Nix apps with Launch Services" >&2
      else
        echo "warning: not signing Nix apps: run discordia/create-signing-keychain.sh as root" >&2
      fi
    '';
}
