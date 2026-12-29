# As in kitty.nix, makes the real binary an app's main executable so that macOS sees the identity that
# mac-apps.nix signs it with. The environment set by the nixpkgs wrapper moves to LSEnvironment.
{
  python3,
  runCommand,
}:
package:
runCommand "${package.name}-unwrapped-app" { inherit (package) meta; } ''
  cp -r ${package} $out
  chmod u+w $out
  chmod -R u+w $out/Applications
  for app in $out/Applications/*.app; do
    ${python3.interpreter} ${./unwrap-app.py} "$app"
  done
''
