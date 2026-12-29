{ lib, ... }:

let
  # disko ERASES only these four NVMe drives for the striped ZFS data pool
  poolDisks = [
    "/dev/disk/by-id/nvme-Samsung_SSD_970_EVO_1TB_S5H9NC0N216399X"
    "/dev/disk/by-id/nvme-Samsung_SSD_970_EVO_Plus_1TB_S59ANM0W561372B"
    "/dev/disk/by-id/nvme-Samsung_SSD_970_EVO_Plus_1TB_S59ANZFN501429Z"
    "/dev/disk/by-id/nvme-Samsung_SSD_970_EVO_Plus_1TB_S6S1NS0T807211W"
  ];

  poolMember = i: device:
    lib.nameValuePair "data${toString i}" {
      type = "disk";
      inherit device;
      content = {
        type = "gpt";
        partitions.zfs = {
          size = "100%";
          content = {
            type = "zfs";
            pool = "data";
          };
        };
      };
    };
in
{
  disko.devices = {
    disk = lib.listToAttrs (lib.imap1 poolMember poolDisks) // {
      # Existing partitions on the internal Apple SSD. Only these two are
      # formatted; the whole disk is never repartitioned.
      esp = {
        type = "disk";
        device = "/dev/disk/by-partlabel/nixos-esp";
        content = {
          type = "filesystem";
          format = "vfat";
          mountpoint = "/boot";
          mountOptions = [ "fmask=0077" "dmask=0077" ];
        };
      };
      system = {
        type = "disk";
        device = "/dev/disk/by-partlabel/nixos";
        content = {
          type = "btrfs";
          extraArgs = [ "-f" ];
          subvolumes = lib.mapAttrs (_: mountpoint: {
            inherit mountpoint;
            mountOptions = [ "compress=zstd" "noatime" ];
          }) {
            "@root" = "/";
            "@nix" = "/nix";
            "@persist" = "/persist";
            "@home" = "/home";
            "@log" = "/var/log";
          };
        };
      };
    };

    zpool.data = {
      type = "zpool";
      # Unset mode = striped (RAID0) across all 4 NVMe drives
      options = {
        ashift = "12";
        autotrim = "on";
      };
      rootFsOptions = {
        compression = "zstd";
        atime = "off";
        xattr = "sa";
        acltype = "posixacl";
        mountpoint = "none";
      };
      datasets.files = {
        type = "zfs_fs";
        mountpoint = "/data";
        options.mountpoint = "legacy";
        mountOptions = [ "nofail" ];
      };
    };
  };

  fileSystems."/persist".neededForBoot = true;
  fileSystems."/var/log".neededForBoot = true;

  # ZFS Kernel & Host Configuration
  boot.supportedFilesystems = [ "zfs" ];
  boot.zfs.forceImportRoot = false;
  networking.hostId = "a500448e";

  # ZFS often lags bleeding-edge kernels; pin to the T2 stable (LTS) kernel
  hardware.apple-t2.kernelChannel = "stable";
}
