{ ... }: {
  nixpkgs.overlays = [
    (final: prev: {
      # nixpkgs makes the app's main executable a wrapper that execs an ad-hoc signed binary in the
      # store, so macOS never sees the identity that mac-apps.nix signs the app with. Make the real
      # binary the main executable, and set PATH without a wrapper.
      kitty = prev.kitty.overrideAttrs (old: {
        postInstall = (old.postInstall or "") + ''
          contents="$out/Applications/kitty.app/Contents"
          extraPath="$out/bin:${
            final.lib.makeBinPath (
              with final;
              [
                imagemagick
                ncurses.dev
                shader-slang
              ]
            )
          }"

          mv "$contents/MacOS/.kitty-wrapped" "$contents/MacOS/kitty"
          rm "$out/bin/kitty"
          makeWrapper "$contents/MacOS/kitty" "$out/bin/kitty" --suffix PATH : "$extraPath"

          ${final.python3.interpreter} - "$contents/Info.plist" "/usr/bin:/bin:/usr/sbin:/sbin:$extraPath" <<'EOF'
          import plistlib
          import sys

          plist, path = sys.argv[1:]
          with open(plist, "rb") as f:
              info = plistlib.load(f)
          info.setdefault("LSEnvironment", {})["PATH"] = path
          with open(plist, "wb") as f:
              plistlib.dump(info, f)
          EOF
        '';
      });
    })
  ];
}
