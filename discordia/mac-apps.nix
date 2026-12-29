{
  pkgs,
  config,
  flakePkgs,
  ...
}:
let
  unwrapApp = pkgs.callPackage ./unwrap-app.nix { };
in
{
  environment.systemPackages = with pkgs; [
    alacritty
    alt-tab-macos
    audacity
    drawio
    kitty
    (unwrapApp mpv)
    (unwrapApp prismlauncher)
    (unwrapApp qbittorrent)
    rectangle
    flakePkgs.tidemark
    flakePkgs.timbre
  ];

  system.activationScripts.applications.text =
    let
      env = pkgs.buildEnv {
        name = "system-applications";
        paths = config.environment.systemPackages;
        pathsToLink = [ "/Applications" ];
      };
      signApp = ''
        # Ad-hoc signatures change with every build, which makes macOS forget the apps' privacy
        # permissions. A fixed identity keeps them.
        signApp() {
          # Vendor signatures are already stable, and carry entitlements that ours cannot.
          if /usr/bin/codesign -dvv "$1" 2>&1 | grep '^Authority=Developer ID Application' >/dev/null; then
            return 0
          fi
          /usr/bin/codesign --force --deep --preserve-metadata=entitlements,flags \
            --keychain "$signingKeychain" --sign "Nix Apps" "$1"
        }
      '';
    in
    pkgs.lib.mkForce ''
      # Set up applications.
      echo "setting up /Applications..." >&2

      appsDir="/Applications/Nix Apps"
      stagingDir="$appsDir/.staging"
      # Records what each installed app was made from and how it was signed, so that unchanged apps are left alone.
      stampsDir="$appsDir/.stamps"
      # Present until Launch Services knows about every installed app, so that a failure is retried.
      registrationPending="$appsDir/.registration-pending"
      signingKeychain=/var/root/nix-apps-signing.keychain-db

      rm -rf "$stagingDir"
      mkdir -p "$stagingDir" "$stampsDir"

      if [ ! -e "$signingKeychain" ]; then
        echo "error: cannot sign Nix apps: run discordia/create-signing-keychain.sh as root" >&2
        exit 1
      fi
      /usr/bin/security unlock-keychain -p nix-apps "$signingKeychain"
      signingIdentity=$(/usr/bin/security find-certificate -c "Nix Apps" -Z "$signingKeychain" | grep '^SHA-1')

      ${signApp}

      # Sign every changed app before installing any, so that a failure leaves the installed apps alone.
      changedApps=()
      for link in ${env}/Applications/*.app; do
        name=$(basename "$link")
        src=$(readlink -f "$link")
        stamp="$src $signingIdentity ${builtins.hashString "sha256" signApp}"
        if [ -e "$appsDir/$name" ] && [ "$(cat "$stampsDir/$name" 2>/dev/null)" = "$stamp" ]; then
          continue
        fi

        # Frameworks cannot be signed unless the symlinks inside them survive.
        ${pkgs.rsync}/bin/rsync --archive --copy-unsafe-links "$src/" "$stagingDir/$name"
        if ! signApp "$stagingDir/$name"; then
          echo "error: could not sign $name" >&2
          rm -rf "$stagingDir"
          exit 1
        fi
        echo "$stamp" >"$stagingDir/$name.stamp"
        changedApps+=("$appsDir/$name")
      done

      for app in "$appsDir"/*.app; do
        name=$(basename "$app")
        if [ -e "$app" ] && [ ! -e "${env}/Applications/$name" ]; then
          echo "removing $name" >&2
          rm -rf "$app" "''${stampsDir:?}/''${name:?}"
        fi
      done

      if [ "''${#changedApps[@]}" -gt 0 ]; then
        touch "$registrationPending"
      fi
      for app in "''${changedApps[@]}"; do
        name=$(basename "$app")
        echo "installing $name" >&2
        rm -rf "$app" "''${stampsDir:?}/''${name:?}"
        mv "$stagingDir/$name" "$app"
        mv "$stagingDir/$name.stamp" "$stampsDir/$name"
      done
      rm -rf "$stagingDir"

      if [ -e "$registrationPending" ]; then
        # Launch Services pins apps that set LSEnvironment to the code hash it last registered.
        # macOS refuses to launch them after that hash changes until they are registered again.
        if launchctl asuser "$(id -u -- ${config.system.primaryUser})" \
          sudo --user=${config.system.primaryUser} -- \
          /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
          -f "$appsDir"/*.app; then
          rm -f "$registrationPending"
        else
          echo "warning: could not register Nix apps with Launch Services; will retry on the next activation" >&2
        fi
      fi
    '';
}
