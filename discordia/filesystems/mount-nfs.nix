{stdenv}:
stdenv.mkDerivation {
  name = "mount-nfs";
  src = ./mount-nfs.sh;
  dontUnpack = true;
  dontBuild = true;
  installPhase = ''
    install -Dm755 $src $out/bin/mount-nfs.sh
  '';
}
