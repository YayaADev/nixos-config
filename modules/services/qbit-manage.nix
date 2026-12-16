{
  config,
  pkgs,
  ...
}: let
  stateDir = "/var/lib/qbit-manage";

  # Plain YAML: a Nix YAML writer would quote the `!ENV` tags and break
  # the credential lookup.
  configFile = ./qbit-manage-config.yml;
in {
  systemd = {
    services.qbit-manage = {
      description = "qBittorrent maintenance: lost hardlinks, orphans, share limits";
      after = [
        "network-online.target"
        "podman-qbittorrent-nox.service"
      ];
      wants = [
        "network-online.target"
        "podman-qbittorrent-nox.service"
      ];

      serviceConfig = {
        Type = "oneshot";
        # No RemainAfterExit: it stops the timer from firing again.
        StateDirectory = "qbit-manage";
        StateDirectoryMode = "0700";
        WorkingDirectory = stateDir;
        # QBIT_USER and QBIT_PASS for the `!ENV` tags in the config.
        EnvironmentFile = config.age.secrets.qbittorrent-webui.path;
      };

      # qbit-manage writes logs/ and .backups/ next to its config, so copy the
      # store file to the writable state dir on each run.
      preStart = ''
        ${pkgs.coreutils}/bin/install -m 0600 -T \
          ${configFile} ${stateDir}/config.yml
      '';

      # --run skips the built-in scheduler; systemd owns the timing.
      script = ''
        ${pkgs.qbit-manage}/bin/qbit-manage \
          --run \
          --web-server=False \
          --config-file ${stateDir}/config.yml
      '';
    };

    timers.qbit-manage = {
      description = "Daily qBittorrent maintenance";
      wantedBy = ["timers.target"];
      timerConfig = {
        OnCalendar = "*-*-* 05:30:00";
        Persistent = true;
        RandomizedDelaySec = "10m";
        Unit = "qbit-manage.service";
      };
    };
  };
}
