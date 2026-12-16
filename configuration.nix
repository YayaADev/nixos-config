{
  lib,
  pkgs,
  ...
}: let
  moduleFiles = lib.filesystem.listFilesRecursive ./modules;
  modules = builtins.filter (path: lib.hasSuffix ".nix" path) moduleFiles;
in {
  imports = modules;

  time.timeZone = "America/Los_Angeles";
  system.stateVersion = "26.05";
  services.resolved.enable = false;

  nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) ["netdata" "claude-code"];

  nixpkgs.overlays = [
    (_final: prev: {
      claude-code = prev.claude-code.overrideAttrs (old: {
        nativeBuildInputs = (old.nativeBuildInputs or []) ++ [prev.python3Packages.pyelftools];
      });
    })
  ];

  programs.git.enable = true;

  environment.systemPackages = with pkgs; [
    alejandra
    vim
    wget
    curl
    htop
    lsof
    tree
    unzip
    zip
    rsync
    nmap
    nettools
    tcpdump
    iotop
    nethogs
    ncdu
    which
    file
    strace
    tmux
    smartmontools
    pciutils
    arp-scan
    dig
    claude-code
    nixd
    deadnix
    statix
    pre-commit
    eza
    bat
    fastfetch
  ];

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      download-buffer-size = 536870912;
      warn-dirty = false;
      # Root eMMC is 56G: GC during a build when free space drops below min-free.
      min-free = 5 * 1024 * 1024 * 1024;
      max-free = 15 * 1024 * 1024 * 1024;
      # Remote builder fetches inputs from the cache, not via the small eMMC.
      builders-use-substitutes = true;
      # Local build trees go to the NVMe; a killed build once filled the eMMC.
      # Cleanup comes from the tmpfiles rule below.
      build-dir = "/var/lib/nix-builds";
    };

    # Hardlink duplicate store files from a timer; cheaper than auto-optimise-store.
    optimise.automatic = true;

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 10d";
    };

    distributedBuilds = true;

    # Offload builds to the x86 PC; kernel builds need too much space on the SBC.
    buildMachines = [
      {
        hostName = "builder";
        systems = [
          "x86_64-linux"
          "aarch64-linux"
        ];
        sshUser = "nixbuilder";
        sshKey = "/root/.ssh/nixbuilder";
        maxJobs = 10;
        speedFactor = 10;
        supportedFeatures = [
          "nixos-test"
          "benchmark"
          "big-parallel"
          "kvm"
        ];
      }
    ];
  };

  system.autoUpgrade = {
    enable = true;
    flake = "/home/nixos/nixos-config#nixos-cm3588";
    # Build only on the remote builder; fail fast if it is down.
    flags = [
      "--max-jobs"
      "0"
    ];
    dates = "04:00";
    # Reboot in the window when kernel/initrd change, so old closures leave the
    # eMMC (/run/booted-system is a GC root). Outside the window: retry next run.
    allowReboot = true;
    rebootWindow = {
      lower = "03:30";
      upper = "05:30";
    };
    # Flake systems ignore --upgrade; stop the module from adding it.
    upgrade = false;
  };

  systemd.tmpfiles.rules = [
    # Upstream's 7-day cleanup for build trees; Nix needs o+x (0755).
    "d /var/lib/nix-builds 0755 root root 7d -"
  ];
}
