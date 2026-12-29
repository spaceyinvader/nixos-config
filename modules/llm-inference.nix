{ config, pkgs, lib, ... }:

let
  llama-cpp-rocm = pkgs.llama-cpp.override {
    rocmSupport = true;
  };
  # Place your default GGUF model here on the ZFS pool
  defaultModel = "/data/models/llm/default.gguf";
in
{
  environment.systemPackages = [ llama-cpp-rocm ];

  systemd.services.llama-cpp = {
    description = "llama.cpp ROCm OpenAI-Compatible Server (GPUs 0,1)";
    after = [ "network.target" "zfs-mount.service" ];
    wants = [ "zfs-mount.service" ];
    wantedBy = [ "multi-user.target" ];

    # Only start once a model file actually exists
    unitConfig.ConditionPathExists = defaultModel;

    environment = {
      HSA_OVERRIDE_GFX_VERSION = "10.3.0";
      HIP_VISIBLE_DEVICES = "0,1";
      ROCR_VISIBLE_DEVICES = "0,1";
    };

    serviceConfig = {
      Type = "simple";
      DynamicUser = true;
      SupplementaryGroups = [ "video" "render" ];
      Restart = "always";
      RestartSec = "5s";
      ExecStart = ''
        ${llama-cpp-rocm}/bin/llama-server \
          --model ${defaultModel} \
          --host 0.0.0.0 \
          --port 8080 \
          --n-gpu-layers 999 \
          --tensor-split 1,1 \
          --ctx-size 32768 \
          --flash-attn \
          --parallel 4 \
          --metrics
      '';
    };
  };
}
