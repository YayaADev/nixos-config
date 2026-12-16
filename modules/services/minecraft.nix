{
  lib,
  pkgs,
  inputs,
  constants,
  private,
  ...
}: let
  cfg = constants.services.minecraft;

  # 6G heap fits the shared 32G box and serves ~10 players.
  heap = "6G";

  # Aikar's G1GC flags, <12G variant (https://docs.papermc.io/paper/aikars-flags).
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
    # Paper from nix-minecraft (nixpkgs papermc is stuck on 1.21.11).
    # 26.3 builds are alpha; clients must match this version.
    package = pkgs.paperServers.paper-26_3;
    declarative = true;
    # TCP 25565 opens via constants.allTcpPorts (networking.nix).
    openFirewall = false;
    # /var/lib is on the NVMe, not the eMMC.
    dataDir = "/var/lib/minecraft";
    jvmOpts = lib.concatStringsSep " " jvmFlags;

    serverProperties = {
      server-port = cfg.port;
      motd = "CM3588 Minecraft";
      gamemode = "survival";
      difficulty = "normal";
      max-players = 10;
      # The tick thread limits ARM: low simulation distance, moderate view.
      view-distance = 10;
      simulation-distance = 6;
      online-mode = true;
      # Required: public via playit.gg. whitelist.json is read-only, so add
      # players in `whitelist` below, not with `/whitelist add`.
      white-list = true;
      enforce-whitelist = true;
      spawn-protection = 0;
      sync-chunk-writes = false;
      network-compression-threshold = 256;
      entity-broadcast-range-percentage = 75;
    };

    # Username = UUID (https://api.mojang.com/users/profiles/minecraft/<name>)
    whitelist = private.minecraftWhitelist;
  };

  nixpkgs.overlays = [inputs.nix-minecraft.overlays.default];
}
