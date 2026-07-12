{
  envVars,
  pkgs,
}: let
  secrets = envVars;
  inherit (pkgs) lib;

  services = {
    adguard = {
      port = 3000;
      hostname = "adguard.home";
      description = "AdGuard Home DNS";
      systemUser = false;
    };
    nginx = {
      port = 80;
      description = "Nginx Web Server";
      systemUser = false;
    };
    cloudflared = {
      port = 7844;
      description = "Cloudflare Tunnel";
      systemUser = true;
      extraGroups = [];
    };
    webdav = {
      port = 8080;
      hostname = "webdav.home";
      description = "WebDAV Server for Obsidian";
      systemUser = false;
    };
    immich = {
      port = 3001;
      hostname = "immich.home";
      description = "Immich Photo Management";
      systemUser = false;
    };
    jellyfin = {
      port = 8096;
      hostname = "jellyfin.home";
      description = "Jellyfin Media Server";
      systemUser = true;
      extraGroups = [
        "video"
        "render"
        "users"
        "media"
      ];
    };
    jellyseerr = {
      port = 5055;
      hostname = "jellyseerr.home";
      description = "Jellyseerr Media Request Management";
      systemUser = false;
    };
    sonarr = {
      port = 8989;
      hostname = "sonarr.home";
      description = "Sonarr TV Series Management";
      systemUser = true;
      extraGroups = [
        "users"
        "media"
      ];
      createHome = true;
      homeDir = "/var/lib/sonarr";
    };
    radarr = {
      port = 7878;
      hostname = "radarr.home";
      description = "Radarr Movie Management";
      systemUser = true;
      extraGroups = [
        "users"
        "media"
      ];
      createHome = true;
      homeDir = "/var/lib/radarr";
    };
    prowlarr = {
      port = 9696;
      hostname = "prowlarr.home";
      description = "Prowlarr Indexer Manager";
      systemUser = true;
      createHome = true;
      homeDir = "/var/lib/prowlarr";
    };
    bazarr = {
      port = 6767;
      hostname = "bazarr.home";
      description = "Bazarr Subtitle Management";
      systemUser = true;
      extraGroups = [
        "users"
        "media"
      ];
      createHome = true;
      homeDir = "/var/lib/bazarr";
    };
    flaresolverr = {
      port = 8191;
      hostname = "flaresolverr.home";
      description = "FlareSolverr CloudFlare Solver";
      systemUser = true;
    };
    qbittorrent = {
      port = 8090;
      hostname = "qbittorrent.home";
      description = "qBittorrent BitTorrent Client";
      systemUser = true;
      uid = 988;
      gid = 983;
      extraGroups = [
        "users"
        "media"
      ];
      createHome = true;
      homeDir = "/var/lib/qbittorrent";
    };
    netdata = {
      port = 19999;
      hostname = "netdata.home";
      description = "Netdata Monitoring";
      systemUser = false;
    };
    tdarr = {
      port = 8265;
      serverPort = 8266;
      hostname = "tdarr.home";
      description = "Tdarr Media Transcoding";
      systemUser = true;
      uid = 972;
      gid = 965;
      extraGroups = [
        "video"
        "render"
        "media"
      ];
      createHome = true;
      homeDir = "/var/lib/tdarr";
    };
    audiobookshelf = {
      port = 13378;
      hostname = "audiobookshelf.home";
      description = "Audiobookshelf Audiobook Server";
      systemUser = true;
      extraGroups = [
        "users"
        "media"
      ];
      createHome = true;
      homeDir = "/var/lib/audiobookshelf";
    };
    blog = {
      port = 8585;
      hostname = "blog.home";
      description = "Quartz Static Blog";
      systemUser = false;
    };
    chaptarr = {
      port = 8789;
      hostname = "chaptarr.home";
      description = "Chaptarr Ebook Manager";
      systemUser = false;
    };
    koshelf = {
      port = 3004;
      hostname = "koshelf.home";
      description = "KoShelf KOReader Highlights Dashboard";
      systemUser = false;
    };
    koinsight = {
      port = 3002;
      hostname = "koinsight.home";
      description = "KoInsight Reading Stats + KOSync Position Sync";
      systemUser = false;
    };
    grammar-quiz = {
      port = 3141;
      hostname = "grammar.home";
      description = "Grammar Quiz";
      systemUser = false;
    };
    unpackerr = {
      description = "Unpackerr Archive Extraction";
      systemUser = true;
      uid = 1001;
      gid = 1001;
      extraGroups = ["media"];
    };
    syncthing = {
      port = 8384;
      hostname = "syncthing.home";
      description = "Syncthing File Sync (Kobo ↔ NAS)";
      systemUser = false;
    };
  };

  mediaGroup = {
    name = "media";
    gid = 980;
  };
in {
  network = {
    inherit (secrets) staticIP;
    inherit (secrets) gateway;
    inherit (secrets) interface;
    inherit (secrets) subnet;
  };

  inherit services;

  inherit mediaGroup;

  ports = lib.mapAttrs (_name: service: service.port) (lib.filterAttrs (_: s: s ? port) services);

  nginxServices = lib.filterAttrs (_name: service: service ? hostname) services;

  systemServices = lib.filterAttrs (_name: service: service.systemUser or false) services;

  allTcpPorts = lib.attrValues (lib.mapAttrs (_name: service: service.port) (lib.filterAttrs (_: s: s ? port) services));
}
