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

      appsDir="/Applications/Nix Apps"
      stagingDir="$appsDir/.staging"
      # Records what each installed app was made from, so that unchanged apps are left alone.
      stampsDir="$appsDir/.stamps"
      signingKeychain=/var/root/nix-apps-signing.keychain-db

      rm -rf "$stagingDir"
      mkdir -p "$stagingDir" "$stampsDir"

      if [ -e "$signingKeychain" ]; then
        /usr/bin/security unlock-keychain -p nix-apps "$signingKeychain"
        signingIdentity=$(/usr/bin/security find-certificate -c "Nix Apps" -Z "$signingKeychain" | grep '^SHA-1')
      else
        signingIdentity=unsigned
        echo "warning: not signing Nix apps: run discordia/create-signing-keychain.sh as root" >&2
      fi

      # Ad-hoc signatures change with every build, which makes macOS forget the apps' privacy
      # permissions. A fixed identity keeps them.
      signApp() {
        # Vendor signatures are already stable, and carry entitlements that ours cannot.
        if [ "$signingIdentity" = unsigned ] ||
          /usr/bin/codesign -dvv "$1" 2>&1 | grep '^Authority=Developer ID Application' >/dev/null; then
          return 0
        fi
        /usr/bin/codesign --force --deep --preserve-metadata=entitlements,flags \
          --keychain "$signingKeychain" --sign "Nix Apps" "$1"
      }

      for app in "$appsDir"/*.app; do
        name=$(basename "$app")
        if [ -e "$app" ] && [ ! -e "${env}/Applications/$name" ]; then
          echo "removing $name" >&2
          rm -rf "$app" "$stampsDir/$name"
        fi
      done

      changedApps=()
      for link in ${env}/Applications/*.app; do
        name=$(basename "$link")
        src=$(readlink -f "$link")
        stamp="$src $signingIdentity"
        if [ -e "$appsDir/$name" ] && [ "$(cat "$stampsDir/$name" 2>/dev/null)" = "$stamp" ]; then
          continue
        fi

        echo "installing $name" >&2
        # Frameworks cannot be signed unless the symlinks inside them survive.
        ${pkgs.rsync}/bin/rsync --archive --copy-unsafe-links "$src/" "$stagingDir/$name"
        rm -f "$stampsDir/$name"
        if signApp "$stagingDir/$name"; then
          signed=1
        else
          signed=
          echo "warning: could not sign $name" >&2
        fi
        rm -rf "$appsDir/$name"
        mv "$stagingDir/$name" "$appsDir/$name"
        # Without a stamp, the next activation tries again.
        if [ -n "$signed" ]; then
          echo "$stamp" >"$stampsDir/$name"
        fi
        changedApps+=("$appsDir/$name")
      done
      rm -rf "$stagingDir"

      if [ "''${#changedApps[@]}" -gt 0 ]; then
        # Launch Services pins apps that set LSEnvironment (kitty) to the code hash it last registered.
        # macOS refuses to launch them after that hash changes until they are registered again.
        launchctl asuser "$(id -u -- ${config.system.primaryUser})" \
          sudo --user=${config.system.primaryUser} -- \
          /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
          -f "''${changedApps[@]}" ||
          echo "warning: could not register Nix apps with Launch Services" >&2
      fi
    '';
}
