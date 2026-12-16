_: {
  # --- Boot Loader ---
  boot.loader.grub.enable = false;
  boot.loader.generic-extlinux-compatible = {
    enable = true;
    # /boot is 511M and each generation is ~45M; 8 fits, 10 would overflow.
    configurationLimit = 8;
  };

  # --- Firmware ---
  hardware.enableRedistributableFirmware = true;

  hardware.graphics = {
    enable = true;
  };

  # RK3588 NPU and media modules for Immich and Jellyfin.
  boot.kernelModules = [
    "rknpu"
    "rockchip_rga"
    "rockchip_vdec"
  ];

  # Silicon Power NVMe drives (Realtek controllers) wedge at near-idle.
  # NVMe is built into the kernel, so use kernel params, not modprobe options.
  boot.kernelParams = [
    # Disable APST: drives stay in operational power states.
    "nvme_core.default_ps_max_latency_us=0"
    # Force ASPM off per link (vendor default is powersave); runtime-tunable.
    "pcie_aspm.policy=performance"
  ];
}
