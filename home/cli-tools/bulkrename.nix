{
  pkgs,
  flakePkgs,
  ...
}:
{
  home.packages = [
    # nixpkgs' metadata check needs pname to match the PyPI name
    (pkgs.ranger.overrideAttrs { pname = "ranger-fm"; })
    flakePkgs.bulkrename
  ];
}
