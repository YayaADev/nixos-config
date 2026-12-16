{
  config,
  constants,
  ...
}: let
  cfg = constants.services.chaptarr;
  hostIP = constants.network.staticIP;
in {
  systemd.tmpfiles.rules = [
    "d /var/lib/chaptarr 0755 99 100 -"
    "d /var/lib/chaptarr/config 0755 99 100 -"
  ];

  virtualisation.oci-containers.containers.chaptarr = {
    image = "docker.io/chaptarr/chaptarr:0.9.936";
    autoStart = true;

    environment = {
      TZ = config.time.timeZone;
    };

    ports = ["${toString cfg.port}:8789"];

    volumes = [
      "/var/lib/chaptarr/config:/config"
      "/data/media:/data/media"
      "/data/media/books:/books"
    ];

    labels."io.containers.autoupdate" = "registry";
    extraOptions = [
      "--add-host=prowlarr:${hostIP}"
      "--add-host=qbittorrent:${hostIP}"
    ];
  };

  networking.firewall.allowedTCPPorts = [cfg.port];
}
