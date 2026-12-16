{
  config,
  constants,
  ...
}: let
  keyDir = "/run/secrets";
in {
  virtualisation.oci-containers.containers.unpackerr = {
    image = "ghcr.io/unpackerr/unpackerr:latest";
    autoStart = true;

    environment = {
      TZ = config.time.timeZone;
      PUID = "1001";
      PGID = "1001";
      UN_INTERVAL = "2m";
      UN_START_DELAY = "1m";
      UN_RETRY_DELAY = "5m";
      UN_MAX_RETRIES = "3";
      UN_PARALLEL = "1";
      UN_FILE_MODE = "0664";
      UN_DIR_MODE = "0775";

      # Radarr
      UN_RADARR_0_URL = "http://radarr.home:${toString constants.services.radarr.port}";
      UN_RADARR_0_API_KEY = "filepath:${keyDir}/radarr-api-key";
      UN_RADARR_0_PATHS_0 = "/data/media/downloads";
      UN_RADARR_0_PROTOCOLS = "torrent";
      UN_RADARR_0_DELETE_ORIG = "false";
      UN_RADARR_0_DELETE_DELAY = "5m";

      # Sonarr
      UN_SONARR_0_URL = "http://sonarr.home:${toString constants.services.sonarr.port}";
      UN_SONARR_0_API_KEY = "filepath:${keyDir}/sonarr-api-key";
      UN_SONARR_0_PATHS_0 = "/data/media/downloads";
      UN_SONARR_0_PROTOCOLS = "torrent";
      UN_SONARR_0_DELETE_ORIG = "false";
      UN_SONARR_0_DELETE_DELAY = "5m";
    };

    volumes = [
      "/data/media/downloads:/data/media/downloads"
      "${config.age.secrets.radarr-api-key.path}:${keyDir}/radarr-api-key:ro"
      "${config.age.secrets.sonarr-api-key.path}:${keyDir}/sonarr-api-key:ro"
    ];

    extraOptions = [
      "--label=io.containers.autoupdate=registry"
    ];
  };
}
