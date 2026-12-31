{
  config,
  lib,
  pkgs,
  ...
}:
let
  # NVML is the only way to set clock offsets on Wayland
  set-gpu-tuning = pkgs.writers.writePython3Bin "set-gpu-tuning" { doCheck = false; } ''
    import ctypes
    import sys

    nvml = ctypes.CDLL("${lib.getLib config.hardware.nvidia.package}/lib/libnvidia-ml.so.1")
    nvml.nvmlErrorString.restype = ctypes.c_char_p


    def call(name, *args):
        if error := getattr(nvml, name)(*args):
            sys.exit(f"{name}: {nvml.nvmlErrorString(error).decode()}")


    core_offset_mhz, power_limit_watts = map(int, sys.argv[1:])
    gpu = ctypes.c_void_p()
    call("nvmlInit_v2")
    call("nvmlDeviceGetHandleByIndex_v2", 0, ctypes.byref(gpu))
    call("nvmlDeviceSetGpcClkVfOffset", gpu, core_offset_mhz)
    call("nvmlDeviceSetPowerManagementLimit", gpu, power_limit_watts * 1000)
    print(f"core offset +{core_offset_mhz} MHz, power limit {power_limit_watts} W")
  '';
  apply =
    coreOffset: powerLimit:
    "${lib.getExe set-gpu-tuning} ${toString coreOffset} ${toString powerLimit}";

  stock = apply 0 350;
  # Within 1% of stock in Cyberpunk 2077 for 40 W less
  efficient = apply 100 300;
  # 8% faster than stock in Cyberpunk 2077. +150 MHz only added another 1%
  boost = apply 100 400;

  gpu-boost = pkgs.writeShellApplication {
    name = "gpu-boost";
    text = ''
      case "''${1:-status}" in
        on) sudo systemctl start gpu-boost.service ;;
        off) sudo systemctl stop gpu-boost.service ;;
        status) ;;
        *)
          echo "usage: gpu-boost [on|off|status]" >&2
          exit 2
          ;;
      esac
      echo "tuning: $(systemctl is-active gpu-tuning.service || true)"
      echo "boost: $(systemctl is-active gpu-boost.service || true)"
      ${lib.getExe' config.hardware.nvidia.package.bin "nvidia-smi"} \
        --query-gpu=power.limit,power.draw,clocks.sm,temperature.gpu --format=csv
    '';
  };
in
{
  systemd.services.gpu-tuning = {
    description = "Undervolt the RTX 3090";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-modules-load.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = efficient;
      ExecStop = stock;
    };
  };

  systemd.services.gpu-boost = {
    description = "Raise the RTX 3090's power limit for games";
    requires = [ "gpu-tuning.service" ];
    after = [ "gpu-tuning.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = boost;
      ExecStop = efficient;
    };
  };

  environment.systemPackages = [ gpu-boost ];
}
