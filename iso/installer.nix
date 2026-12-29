{ pkgs, lib, disko, ... }:

let
  sshKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPuf1usu26/w0SHsCZ1eMzKGchJGUKJISUIlVgkDayCu spaceyinvader@gmail.com"
  ];
in
{
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    extra-substituters = [ "https://cache.soopy.moe" ];
    extra-trusted-public-keys = [
      "cache.soopy.moe-1:0RZVsQeR+GOh0VQI9rvnHz55nVXkFardDqfm4+afjPo="
    ];
  };

  hardware.enableRedistributableFirmware = true;
  boot.supportedFilesystems = [ "zfs" ];
  hardware.apple-t2.kernelChannel = "stable";

  boot.kernelParams = [ "console=tty0" "console=ttyS0,115200n8" ];

  networking = {
    hostName = "installer";
    useDHCP = lib.mkDefault true;
  };

  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "prohibit-password";
      PasswordAuthentication = false;
    };
  };
  users.users.root.openssh.authorizedKeys.keys = sshKeys;
  users.users.nixos.openssh.authorizedKeys.keys = sshKeys;

  programs.mosh.enable = true;

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    settings.publish = {
      disable-publishing = false;
      publish-addresses = true;
    };
  };

  services.tailscale.enable = true;

  systemd.services.tailscale-autoconnect = {
    description = "Join tailnet when an auth key is present";
    after = [ "network-online.target" "tailscaled.service" ];
    wants = [ "network-online.target" "tailscaled.service" ];
    wantedBy = [ "multi-user.target" ];
    unitConfig.ConditionPathExists = "/etc/tailscale-authkey";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    path = [ pkgs.tailscale pkgs.jq ];
    script = ''
      sleep 2
      state=$(tailscale status --json | jq -r .BackendState)
      [ "$state" = "Running" ] && exit 0
      tailscale up \
        --auth-key=file:/etc/tailscale-authkey \
        --hostname="installer-$(cut -c1-6 /etc/machine-id)" \
        --ssh
    '';
  };

  environment.systemPackages = with pkgs; [
    git
    nixos-anywhere
    disko.packages.${pkgs.stdenv.hostPlatform.system}.default
    nixos-facter
    helix
    neovim
    nil
    nixfmt
    ripgrep
    fd
    bat
    eza
    fzf
    jq
    yq-go
    btop
    tmux
    ncdu
    ethtool
    tcpdump
    nmap
    mtr
    iperf3
    socat
    dnsutils
    iw
    curl
    wget
    rsync
    tio
    incus
    parted
    gptfdisk
    cryptsetup
    lvm2
    mdadm
    btrfs-progs
    xfsprogs
    e2fsprogs
    dosfstools
    exfatprogs
    ntfs3g
    efibootmgr
    efivar
    nvme-cli
    hdparm
    sdparm
    pciutils
    usbutils
    lshw
    dmidecode
    inxi
    lm_sensors
    smartmontools
    fio
    stress-ng
    memtester
    nvtopPackages.amd
    sg3_utils
    lsscsi
    ledmon
    ddrescue
    testdisk
    partclone
    restic
    rclone
    pv
    zstd
    sops
    age
    ssh-to-age
    gnupg
  ];

  isoImage.squashfsCompression = "zstd -Xcompression-level 6";
}
