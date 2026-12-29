{
  description = "MacPro7,1 (gojira) Dual W6800X Duo AI & Agentic Homelab Flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    impermanence.url = "github:nix-community/impermanence";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixos-hardware, disko, home-manager, ... }@inputs: {
    # Main MacPro7,1 Host
    nixosConfigurations.gojira = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs; };
      modules = [
        nixos-hardware.nixosModules.apple-t2
        disko.nixosModules.disko
        inputs.impermanence.nixosModules.impermanence
        home-manager.nixosModules.home-manager

        ./hosts/gojira/hardware-configuration.nix
        ./hosts/gojira/disko.nix
        ./hosts/gojira/default.nix

        ./modules/hardware-rocm.nix
        ./modules/memory.nix
        ./modules/impermanence.nix
        ./modules/llm-inference.nix
        ./modules/comfyui-rocm.nix
        ./modules/agents-containers.nix

        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            users.johnny = import ./home/johnny.nix;
          };
        }
      ];
    };

    # Custom T2 + ZFS Installer ISO (`nix build .#iso`)
    packages.x86_64-linux.iso = (nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs disko; };
      modules = [
        "${nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
        nixos-hardware.nixosModules.apple-t2
        ./iso/installer.nix
      ];
    }).config.system.build.isoImage;
  };
}
