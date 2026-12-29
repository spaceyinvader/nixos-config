{ config, lib, pkgs, modulesPath, ... }:

{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  # Apple T2 NVMe, USB, PCIe storage, and ATTO ExpressSAS HBA controllers
  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "nvme"
    "usbhid"
    "usb_storage"
    "sd_mod"
    "ahci"
    "mpt3sas"
    "esas2r"
  ];
  boot.initrd.kernelModules = [ "amdgpu" ];

  # Virtualization + Apple SMC & CPU thermal sensors for mbpfan
  boot.kernelModules = [
    "kvm-intel"
    "applesmc"
    "coretemp"
  ];
  boot.extraModulePackages = [ ];

  # Required for 64-bit PCIe BAR allocation across dual W6800X Duo MPX modules (4x Navi 21 GPUs)
  boot.kernelParams = [
    "pci=realloc"
    "pci=assign-busses"
    "amdgpu.ppfeaturemask=0xffffffff"
  ];

  swapDevices = [ ];

  networking.useDHCP = lib.mkDefault true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
  hardware.enableRedistributableFirmware = true;
}
