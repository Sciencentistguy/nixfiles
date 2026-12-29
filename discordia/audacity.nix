{ ... }: {
  nixpkgs.overlays = [
    (
      final: prev:
      let
        libraries = final.lib.makeLibraryPath (
          with final;
          [
            ffmpeg
            libjack2
          ]
        );
      in
      {
        # As in kitty.nix, make the real binary the app's main executable so that macOS sees the identity
        # that mac-apps.nix signs it with. Repackaging the built app avoids recompiling it.
        audacity = final.runCommand prev.audacity.name { inherit (prev.audacity) meta; } ''
          cp -r ${prev.audacity} $out
          chmod -R u+w $out
          contents=$out/Applications/audacity.app/Contents
          mv $contents/MacOS/.audacity-wrapped $contents/MacOS/audacity

          ${final.python3.interpreter} - $contents/Info.plist ${libraries} <<'EOF'
          import plistlib
          import sys

          plist, libraries = sys.argv[1:]
          with open(plist, "rb") as f:
              info = plistlib.load(f)
          info.setdefault("LSEnvironment", {})["DYLD_LIBRARY_PATH"] = libraries
          with open(plist, "wb") as f:
              plistlib.dump(info, f)
          EOF

          # The original launcher runs the unsigned app in the store. Run the installed, signed one.
          rm $out/bin/audacity
          cat >$out/bin/audacity <<'EOF'
          #!${final.runtimeShell}
          export DYLD_LIBRARY_PATH="${libraries}''${DYLD_LIBRARY_PATH:+:$DYLD_LIBRARY_PATH}"
          exec "/Applications/Nix Apps/audacity.app/Contents/MacOS/audacity" "$@"
          EOF
          chmod +x $out/bin/audacity
        '';
      }
    )
  ];
}
