{ config, pkgs, lib, ... }:

{
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      rocmPackages.clr.icd
      rocmPackages.rocm-runtime
    ];
  };

  # Global ROCm compatibility override for Navi 21 (W6800X Duo / RX 6800XT)
  environment.variables = {
    HSA_OVERRIDE_GFX_VERSION = "10.3.0";
    ROCM_PATH = "${pkgs.rocmPackages.clr}";
  };

  # Link /opt/rocm and provision ZFS model/output directories
  systemd.tmpfiles.rules = [
    "L+ /opt/rocm - - - - ${pkgs.rocmPackages.clr}"
    "d /data/models 0775 root render -"
    "d /data/models/llm 0775 root render -"
    "d /data/models/comfyui 0775 root render -"
    "d /data/comfyui-output 0775 root render -"
  ];
}
