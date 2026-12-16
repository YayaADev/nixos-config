{
  config,
  constants,
  ...
}: let
  cfg = constants.services.koshelf;
in {
  systemd.tmpfiles.rules = [
    "d /var/lib/koshelf 0755 1000 1000 -"
  ];

  virtualisation.oci-containers.containers.koshelf = {
    image = "ghcr.io/devtigro/koshelf:latest";
    autoStart = true;

    environment = {
      KOSHELF_LIBRARY_PATH = "/books";
      KOSHELF_PORT = "3000";
      KOSHELF_TIMEZONE = config.time.timeZone;
      KOSHELF_TITLE = "KoShelf";
    };

    ports = ["${toString cfg.port}:3000"];

    volumes = [
      "/var/lib/koshelf:/data"
      "/data/reader-library:/books:ro"
      "/data/boox-koreader-data/settings:/settings:ro"
    ];

    labels."io.containers.autoupdate" = "registry";
    extraOptions = [
      "--group-add=980"
      "--unsetenv=KOSHELF_STATISTICS_DB"
    ];
  };
}
