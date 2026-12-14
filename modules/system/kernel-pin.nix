{
  inputs,
  lib,
  ...
}: let
  # Build the vendor kernel from the pinned nixpkgs-kernel, not the system pkgs.
  # A main nixpkgs bump then keeps the same kernel path, so it does not recompile.
  kpkgs = inputs.nixpkgs-kernel.legacyPackages.aarch64-linux;
  vendorKernel = kpkgs.callPackage (inputs.friendlyelecCM3588 + "/pkgs/kernel/vendor.nix") {
    kernelDefconfig = "nanopi6_linux_defconfig";
  };
in {
  # The cm3588 module sets this at normal priority from the system pkgs.
  boot.kernelPackages = lib.mkForce (kpkgs.linuxPackagesFor vendorKernel);
}
