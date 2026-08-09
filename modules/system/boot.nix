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
}
