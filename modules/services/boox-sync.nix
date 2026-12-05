{
  constants,
  pkgs,
  ...
}: let
  cfg = constants.services.syncthing;
in {
  services.syncthing = {
    enable = true;
    guiAddress = "0.0.0.0:${toString cfg.port}";
    openDefaultPorts = true;

    overrideDevices = true;
    overrideFolders = true;

    settings = {
      gui = {
        insecure = true;
      };

      options = {
        # Disable global discovery/relay — everything is on Tailscale/LAN
        globalAnnounceEnabled = false;
        relaysEnabled = false;
        localAnnounceEnabled = true;
        urAccepted = -1; # decline usage reporting
      };

      devices = {
        boox-go7 = {
          id = "RVM6OHK-3DLFD37-EXXEE3N-RPSUZHB-MIGZRTL-SPFHY7T-EEWTKVD-FAHOZQW";
          name = "boox-go7";
        };
      };

      folders = {
        # Folder id stays "kobo" on purpose. Renaming it would force a
        # re-pair on the Boox. It lands at /sdcard/Books on the device.
        kobo = {
          path = "/data/reader-library";
          label = "Books";
          devices = ["boox-go7"];
          versioning = {
            type = "trashcan";
            params.cleanoutDays = "14";
          };
        };
        boox-koreader-data = {
          path = "/data/boox-koreader-data";
          label = "Boox KOReader Data";
          devices = ["boox-go7"];
          versioning = {
            type = "trashcan";
            params.cleanoutDays = "14";
          };
        };
      };
    };
  };

  systemd = {
    # Pre-create dirs that Syncthing needs to write into, owned by the syncthing user.
    tmpfiles.rules = [
      "d /data/reader-library 0755 syncthing syncthing -"
      "d /data/reader-library/inbox 0755 syncthing syncthing -"
      "d /data/boox-koreader-data 0755 syncthing syncthing -"
    ];

    services.export-boox-books = {
      description = "Export Chaptarr ebooks for Boox delivery";
      after = ["data-media.mount"];
      wants = ["data-media.mount"];
      serviceConfig = {
        Type = "oneshot";
        User = "syncthing";
        Group = "syncthing";
      };
      script = ''
        ${pkgs.rsync}/bin/rsync \
          --archive \
          --no-owner \
          --no-group \
          --chmod=Du=rwx,Dgo=rx,Fu=rw,Fgo=r \
          --delete \
          --delete-delay \
          --prune-empty-dirs \
          --filter='protect /.stfolder/' \
          --include='*/' \
          --include='*.epub' \
          --exclude='*' \
          /data/media/books/ /data/reader-library/inbox/
      '';
    };

    timers.export-boox-books = {
      description = "Refresh Boox ebook export";
      wantedBy = ["timers.target"];
      timerConfig = {
        OnBootSec = "2min";
        OnUnitActiveSec = "5min";
        Persistent = true;
        Unit = "export-boox-books.service";
      };
    };

    # Syncthing web UI port (sync ports are opened by openDefaultPorts above)
  };

  networking.firewall.allowedTCPPorts = [cfg.port];
}
