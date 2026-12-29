{
  pkgs,
  flakePkgs,
  ...
}:
{
  programs.beets.enable = true;
  programs.beets.package = pkgs.beets;

  programs.beets.settings = {
    directory = "/media/Music";
    plugins = [
      "badfiles"
      "chroma"
      "duplicates"
      "edit"
      "embedart"
      "fetchart"
      "fromfilename"
      "mbsubmit"
      "mbsync"
      "musicbrainz"
      "missing"
      "replaygain"
      "scrub"
    ];
    # Ideally this would be set, but if the only art that exists is <1000, I still want to fetch
    # it.
    # fetchart.minwidth = 1000;
    fetchart.sources = [
      "filesystem"
      { coverart = "release"; }
      { coverart = "releasegroup"; }
    ];
    import.timid = true;
    replaygain = {
      auto = false;
      backend = "ffmpeg";
    };
  };
}
