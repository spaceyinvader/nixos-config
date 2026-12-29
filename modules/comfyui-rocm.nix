{ config, pkgs, lib, ... }:

let
  pythonEnv = pkgs.python312.withPackages (ps: with ps; [
    torch-bin
    torchvision
    torchaudio
    safetensors
    einops
    accelerate
    transformers
    scipy
    tqdm
    psutil
    aiohttp
    pyyaml
    pillow
    opencv4
    imageio
    imageio-ffmpeg
    gguf
  ]);

  mkComfyWorker = { name, gpuId, port }: {
    description = "ComfyUI ROCm Worker (${name} on GPU ${gpuId}, Port ${port})";
    after = [ "network.target" "zfs-mount.service" "comfyui-setup.service" ];
    requires = [ "comfyui-setup.service" ];
    wantedBy = [ "multi-user.target" ];

    environment = {
      HSA_OVERRIDE_GFX_VERSION = "10.3.0";
      HIP_VISIBLE_DEVICES = gpuId;
      ROCR_VISIBLE_DEVICES = gpuId;
      PYTORCH_HIP_ALLOC_CONF = "garbage_collection_threshold:0.8,max_split_size_mb:512";
    };

    serviceConfig = {
      Type = "simple";
      User = "comfyui";
      Group = "render";
      WorkingDirectory = "/var/lib/comfyui";
      StateDirectory = "comfyui";
      Restart = "always";
      RestartSec = "5s";
      ExecStart = ''
        ${pythonEnv}/bin/python /var/lib/comfyui/main.py \
          --listen 0.0.0.0 \
          --port ${port} \
          --output-directory /data/comfyui-output/${name} \
          --temp-directory /tmp/comfyui-${name} \
          --extra-model-paths-config /var/lib/comfyui/extra_model_paths.yaml \
          --use-pytorch-cross-attention
      '';
    };
  };
in
{
  users.users.comfyui = {
    isSystemUser = true;
    group = "render";
    extraGroups = [ "video" ];
    home = "/var/lib/comfyui";
    createHome = true;
  };

  # One-shot bootstrap to clone ComfyUI + configure shared ZFS model paths on first boot
  systemd.services.comfyui-setup = {
    description = "Bootstrap ComfyUI repository and ZFS model paths";
    after = [ "network-online.target" "zfs-mount.service" ];
    wants = [ "network-online.target" ];
    wantedBy = [ "multi-user.target" ];
    path = [ pkgs.git pkgs.coreutils ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      User = "comfyui";
      Group = "render";
    };

    script = ''
      mkdir -p /data/comfyui-output/video /data/comfyui-output/image
      if [ ! -d /var/lib/comfyui/.git ]; then
        git clone https://github.com/comfyanonymous/ComfyUI.git /var/lib/comfyui
      fi

      cat > /var/lib/comfyui/extra_model_paths.yaml <<EOF
      zfs_shared:
        base_path: /data/models/comfyui/
        checkpoints: checkpoints/
        clip: clip/
        clip_vision: clip_vision/
        configs: configs/
        controlnet: controlnet/
        diffusion_models: diffusion_models/
        embeddings: embeddings/
        loras: loras/
        text_encoders: text_encoders/
        upscale_models: upscale_models/
        vae: vae/
      EOF
    '';
  };

  # GPU 2 -> Video / Heavy workflows (Port 8190)
  systemd.services.comfyui-video = mkComfyWorker {
    name = "video";
    gpuId = "2";
    port = "8190";
  };

  # GPU 3 -> Image / Parallel workflows (Port 8191)
  systemd.services.comfyui-image = mkComfyWorker {
    name = "image";
    gpuId = "3";
    port = "8191";
  };
}
