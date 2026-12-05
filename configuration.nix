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
      # The root eMMC is 56G. If free space in /nix/store drops below
      # min-free during a build, Nix collects garbage until max-free is free.
      min-free = 5 * 1024 * 1024 * 1024;
      max-free = 15 * 1024 * 1024 * 1024;
      # The remote builder fetches build inputs from the binary cache itself.
      # Without this, the box downloads every input to its own small eMMC
      # first, then copies it to the builder.
      builders-use-substitutes = true;
    };

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 10d";
    };

    distributedBuilds = true;

    # Offload builds to x86 PC — kernel compilation takes too much storage on SBC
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
    # --max-jobs 0: build only on the remote builder. If the builder is down,
    # the upgrade fails fast and does not fill the eMMC with a local build.
    flags = [
      "--impure"
      "--max-jobs"
      "0"
    ];
    dates = "04:00";
    allowReboot = false;
    # Flake systems ignore --upgrade. This stops the module from adding it.
    upgrade = false;
  };
}
