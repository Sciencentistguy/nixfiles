{stdenvNoCC}:
stdenvNoCC.mkDerivation {
  pname = "vuescan";
  version = "9.8.60";
  src = fetchTarball {
    url = "https://www.hamrick.com/files/vuex6498.tgz";
    hash = "sha256-Nm/smMthHkhXFva7qczJEsuHUkExoEhfghKaxaNTXlY=";
  };
  dontBuild = true;
  installPhase = ''
    install -Dm644 vuescan.svg $out/share/icons/hicolor/scalable.apps/vuescan.svg
    install -Dm644 vuescan.rul $out/lib/udev/rules.d/60-vuescan.rules
    install -Dm755 vuescan $out/bin/vuescan
  '';
}
