{ ... }:

{
  # Start every boot with an empty root. The previous one is kept as @root-prev.
  boot.initrd.systemd.enable = true;
  boot.initrd.systemd.services.rollback-root = {
    description = "Reset the btrfs root subvolume";
    wantedBy = [ "initrd.target" ];
    requires = [ "dev-disk-by\\x2dpartlabel-nixos.device" ];
    after = [ "dev-disk-by\\x2dpartlabel-nixos.device" ];
    before = [ "sysroot.mount" ];
    unitConfig.DefaultDependencies = "no";
    serviceConfig.Type = "oneshot";
    script = ''
      mkdir -p /btrfs
      mount -o subvol=/ /dev/disk/by-partlabel/nixos /btrfs
      if [ -e /btrfs/@root ]; then
        if [ -e /btrfs/@root-prev ]; then
          btrfs subvolume delete -R /btrfs/@root-prev
        fi
        mv /btrfs/@root /btrfs/@root-prev
      fi
      btrfs subvolume create /btrfs/@root
      umount /btrfs
    '';
  };

  environment.persistence."/persist" = {
    hideMounts = true;
    directories = [
      "/var/lib/nixos"
      "/var/lib/systemd"
      "/var/lib/tailscale"
      "/var/lib/containers"
      { directory = "/var/lib/comfyui"; user = "comfyui"; group = "render"; mode = "0750"; }
    ];
    files = [ "/etc/machine-id" ];
  };

  services.openssh.hostKeys = [
    { type = "ed25519"; path = "/persist/etc/ssh/ssh_host_ed25519_key"; }
  ];

  # /etc/shadow is wiped each boot, so the password comes from /persist
  users.mutableUsers = false;
  users.users.johnny.hashedPasswordFile = "/persist/passwords/johnny";
}
