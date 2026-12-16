{
  lib,
  pkgs,
  inputs,
  constants,
  ...
}: let
  cfg = constants.services.minecraft;

  # Sized for this box: 32 GB RAM shared with Immich ML, Jellyfin, Postgres,
  # *arr stack, etc. (~19 GB typically free). 6 GB heap comfortably serves
  # ~10 players; more heap only lengthens GC pauses.
  heap = "6G";

  # Aikar's G1GC flags (https://docs.papermc.io/paper/aikars-flags),
  # the <12 GB heap variant. G1RSetUpdatingPauseIntervalMillis omitted:
  # it no longer exists in JDK 21+.
  jvmFlags = [
    "-Xms${heap}"
    "-Xmx${heap}"
    "-XX:+UseG1GC"
    "-XX:+ParallelRefProcEnabled"
    "-XX:MaxGCPauseMillis=200"
    "-XX:+UnlockExperimentalVMOptions"
    "-XX:+DisableExplicitGC"
    "-XX:+AlwaysPreTouch"
    "-XX:G1NewSizePercent=30"
    "-XX:G1MaxNewSizePercent=40"
    "-XX:G1HeapRegionSize=8M"
    "-XX:G1ReservePercent=20"
    "-XX:G1HeapWastePercent=5"
    "-XX:G1MixedGCCountTarget=4"
    "-XX:InitiatingHeapOccupancyPercent=15"
    "-XX:G1MixedGCLiveThresholdPercent=90"
    "-XX:SurvivorRatio=32"
    "-XX:+PerfDisableSharedMem"
    "-XX:MaxTenuringThreshold=1"
    "-Dusing.aikars.flags=https://mcflags.emc.gs"
    "-Daikars.new.flags=true"
  ];
in {
  # nixpkgs 0d8ee6d kills the server on fchown (~@chown); Paper calls it on start.
  # Return EPERM instead: the JDK ignores a failed fchown.
  systemd.services.minecraft-server.serviceConfig.SystemCallErrorNumber = "EPERM";

  services.minecraft-server = {
    enable = true;
    eula = true;
    # PaperMC (vanilla-compatible, much faster tick loop on the A76 cores),
    # from nix-minecraft since nixpkgs' papermc is stuck on 1.21.11.
    # Clients must match this Minecraft version. 26.3 builds are ALPHA for
    # now; this tracks the newest 26.3 build on `nix flake update nix-minecraft`.
    package = pkgs.paperServers.paper-26_3;
    declarative = true;
    # TCP 25565 is opened centrally via constants.allTcpPorts (networking.nix).
    openFirewall = false;
    # /var/lib is on the NVMe Btrfs RAID1, not the eMMC.
    dataDir = "/var/lib/minecraft";
    jvmOpts = lib.concatStringsSep " " jvmFlags;

    serverProperties = {
      server-port = cfg.port;
      motd = "CM3588 Minecraft";
      gamemode = "survival";
      difficulty = "normal";
      max-players = 10;
      # Main tick thread is the bottleneck on ARM: keep simulation distance
      # low, view distance moderate (Paper sends distant chunks cheaply).
      view-distance = 10;
      simulation-distance = 6;
      online-mode = true;
      # Required: server is publicly reachable via playit.gg.
      # whitelist.json is a read-only Nix store link, so in-game
      # `/whitelist add` won't persist — add players below instead.
      white-list = true;
      enforce-whitelist = true;
      spawn-protection = 0;
      sync-chunk-writes = false;
      network-compression-threshold = 256;
      entity-broadcast-range-percentage = 75;
    };

    # Username = UUID (lookup: https://api.mojang.com/users/profiles/minecraft/<name>)
    whitelist = {
      TheShepardASJ = "0883f198-5b43-4d0b-a2a5-a9baaa573ac4";
      KillYourVibe = "3292e1ea-e7a6-4fba-8f00-613aee653b00";
      GuyWithShorts = "7f1d2cd1-0dbc-402e-a052-c6f14c5356ea";
    };
  };

  nixpkgs.overlays = [inputs.nix-minecraft.overlays.default];
}
