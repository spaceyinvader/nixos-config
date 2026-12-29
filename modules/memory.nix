{ config, pkgs, lib, ... }:

{
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 15; # ~48GB compressed swap headroom on 320GB+ RAM
  };

  boot.kernel.sysctl = {
    # Keep large GGUF/safetensor weights cached in RAM instead of aggressively swapping
    "vm.swappiness" = 10;
    "vm.vfs_cache_pressure" = 50;
    # Tune dirty page writebacks for fast NVMe ZFS RAID0 pool
    "vm.dirty_background_ratio" = 5;
    "vm.dirty_ratio" = 15;
    # Increase max memory map areas for large multi-GPU LLM & Python workloads
    "vm.max_map_count" = 1048576;
  };
}
