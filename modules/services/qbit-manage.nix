{
  config,
  pkgs,
  ...
}: let
  stateDir = "/var/lib/qbit-manage";

  # Plain YAML file, not generated text. The `!ENV` entries are real YAML tags
  # (modules/util.py:1491 registers a constructor), so a Nix YAML writer would
  # quote them and break the credential lookup.
  configFile = ./qbit-manage-config.yml;
in {
  systemd = {
    # Create the state directory early so the env file can be placed before
    # the first run.
    tmpfiles.rules = [
      "d ${stateDir} 0700 root root -"
      "d ${stateDir}/logs 0700 root root -"
    ];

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
        # No RemainAfterExit. That flag is what stopped setup-media-acls.timer
        # from ever firing again.
        WorkingDirectory = stateDir;
        # QBIT_USER and QBIT_PASS for the `!ENV` tags in the config.
        EnvironmentFile = config.age.secrets.qbittorrent-webui.path;
      };

      # The config dir must be writable. modules/util.py:335 creates logs/ and
      # .backups/ inside it, so the store path cannot be used directly.
      # Copying each run keeps the repo the single source of truth.
      preStart = ''
        ${pkgs.coreutils}/bin/install -m 0600 -T \
          ${configFile} ${stateDir}/config.yml
      '';

      # --run bypasses the built-in scheduler so systemd owns the timing.
      # Logs land in ${stateDir}/logs/ by default.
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
