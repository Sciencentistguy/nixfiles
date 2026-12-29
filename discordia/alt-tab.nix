{ ... }: {
  nixpkgs.overlays = [
    (final: prev: {
      alt-tab-macos = prev.alt-tab-macos.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./alt-tab-unlock-pro.patch ];
      });
    })
  ];
}
