{pkgs, ...}: {
  # --- Boot Loader ---
  boot.loader.grub.enable = false;
  boot.loader.generic-extlinux-compatible = {
    enable = true;
    # /boot is a 511M FAT partition and each generation costs ~45M
    # (kernel Image + initrd + dtbs), so 8 fits with headroom while 10
    # would overflow it and start failing rebuilds. Recovery from a bad
    # update depends on having a known-good generation still in the menu.
    configurationLimit = 8;
  };

  # --- Firmware ---
  hardware.firmware = [pkgs.linux-firmware];
  hardware.enableRedistributableFirmware = true;

  hardware.graphics = {
    enable = true;
  };

  # Kernel modules for RK3588 hardware acceleration & NPU support
  # Used for immich & jellyfin
  boot.kernelModules = [
    "rknpu"
    "rockchip_rga"
    "rockchip_vdec"
  ];

  # NVMe/PCIe power management (see learnings/incident-2026-04-15 and the
  # Sep 2026 nvme0 dropout). Both incidents hit the Silicon Power drives with
  # Realtek controllers (RTS5762 / RTS5765DL), which wedged in firmware at
  # near-idle (Sep: "Device not ready; aborting reset, CSTS=0x1"). nvme0 also
  # ignores the APST table Linux programs. NVMe is built into this kernel,
  # so these must be kernel params (modprobe options would be ignored).
  boot.kernelParams = [
    # Disable APST: drives stay in operational power states.
    "nvme_core.default_ps_max_latency_us=0"
    # Actively clear ASPM L1 on every link (vendor defconfig defaults to
    # powersave). Unlike pcie_aspm=off, this is deterministic and can be
    # toggled at runtime via /sys/module/pcie_aspm/parameters/policy.
    "pcie_aspm.policy=performance"
  ];
}
