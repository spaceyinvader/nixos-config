{ config, pkgs, lib, ... }:

let
  sshKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPuf1usu26/w0SHsCZ1eMzKGchJGUKJISUIlVgkDayCu spaceyinvader@gmail.com"
  ];
in
{
  networking.hostName = "gojira";
  time.timeZone = "America/Los_Angeles";

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
    extra-substituters = [ "https://cache.soopy.moe" ];
    extra-trusted-public-keys = [
      "cache.soopy.moe-1:0RZVsQeR+GOh0VQI9rvnHz55nVXkFardDqfm4+afjPo="
    ];
  };

  nixpkgs.config = {
    allowUnfree = true;
    rocmSupport = true;
  };

  # Bootloader (Apple T2 shared ESP)
  boot.loader = {
    systemd-boot = {
      enable = true;
      configurationLimit = 10;
    };
    efi.canTouchEfiVariables = false; # Required on Apple T2 Macs to prevent NVRAM issues
  };

  # Thermal & Fan Control (MacPro7,1 + Dual W6800X Duo GPUs)
  services.mbpfan = {
    enable = true;
    aggressive = true;
    settings.general = {
      low_temp = 55;
      high_temp = 62;
      max_temp = 78;
      polling_interval = 1;
    };
  };

  # Primary Admin User
  users.users.johnny = {
    isNormalUser = true;
    extraGroups = [ "wheel" "video" "render" "podman" ];
    openssh.authorizedKeys.keys = sshKeys;
  };
  users.users.root.openssh.authorizedKeys.keys = sshKeys;

  # Headless SSH & Tailscale VPN
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "prohibit-password";
      PasswordAuthentication = false;
    };
  };

  services.tailscale = {
    enable = true;
    useRoutingFeatures = "both";
    openFirewall = true;
  };

  networking.firewall = {
    enable = true;
    # Allow full internal access over the encrypted Tailscale interface
    trustedInterfaces = [ config.services.tailscale.interfaceName ];
    allowedUDPPorts = [ config.services.tailscale.port ];
    allowedTCPPorts = [
      22   # SSH
      3000 # Open WebUI
      5678 # n8n Agent Workflows
      8080 # llama.cpp OpenAI-compatible API
      8190 # ComfyUI Worker (GPU 2 - Video/Heavy)
      8191 # ComfyUI Worker (GPU 3 - Image/Parallel)
    ];
  };

  environment.systemPackages = with pkgs; [
    # Core & Monitoring
    git
    htop
    btop
    tmux
    lm_sensors
    pciutils
    usbutils

    # AMD ROCm Diagnostics
    nvtop
    rocmPackages.rocminfo
    rocmPackages.rocm-smi

    # NVMe & ATTO ExpressSAS / JBOD Storage Utilities
    nvme-cli
    smartmontools
    sg3_utils
    lsscsi
    sdparm
    hdparm
    ledmon
    fio
  ];

  system.stateVersion = "26.11";
}
