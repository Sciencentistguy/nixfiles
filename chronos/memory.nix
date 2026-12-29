{
  # Compressed swap so memory exhaustion degrades gradually instead of thrashing the page cache.
  zramSwap.enable = true;

  # Kill the biggest offender while the system is still responsive, preferring browser processes.
  services.earlyoom = {
    enable = true;
    freeMemThreshold = 2;
    freeSwapThreshold = 10;
    extraArgs = [
      "--prefer"
      "(^|/)(firefox|\\.firefox-wrappe|Isolated Web Co)$"
    ];
  };
}
