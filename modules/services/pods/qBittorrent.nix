{
  config,
  pkgs,
  constants,
  ...
}: let
  serviceConfig = constants.services.qbittorrent;

  qbtUser = "qbittorrent";
  qbtGroup = "qbittorrent";

  # Gluetun control server auth. The API key is generated on the host at first
  # start and never enters the Nix store or this repository.
  gluetunAuthDir = "/var/lib/gluetun/auth";
  gluetunHeaderFile = "${gluetunAuthDir}/api-header";
in {
  virtualisation.podman.enable = true;

  systemd = {
    tmpfiles.rules = [
      "d /var/lib/gluetun 0750 root root -"
      "d ${gluetunAuthDir} 0700 root root -"
      "d /var/lib/${qbtUser} 0750 ${qbtUser} ${qbtGroup} -"
      "d /var/lib/${qbtUser}/qBittorrent 0750 ${qbtUser} ${qbtGroup} -"
      "d /var/lib/${qbtUser}/qBittorrent/config 0750 ${qbtUser} ${qbtGroup} -"
    ];

    services = {
      # Gluetun v3.39.1 and later deny every control server route by default.
      # This unit creates one API key that may only read the OpenVPN status.
      gluetun-auth-init = {
        description = "Create Gluetun control server API key and auth config";
        wantedBy = ["multi-user.target"];
        before = ["podman-gluetun.service"];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          set -eu
          umask 077
          dir=${gluetunAuthDir}
          if [ ! -s "$dir/api-key" ]; then
            ${pkgs.openssl}/bin/openssl rand -hex 24 > "$dir/api-key"
          fi
          key=$(cat "$dir/api-key")
          printf 'X-API-Key: %s\n' "$key" > "${gluetunHeaderFile}"
          cat > "$dir/config.toml" <<EOF
          [[roles]]
          name = "status-readonly"
          routes = ["GET /v1/vpn/status"]
          auth = "apikey"
          apikey = "$key"
          EOF
        '';
      };

      podman-gluetun = {
        requires = ["gluetun-auth-init.service"];
        after = ["gluetun-auth-init.service"];
      };

      mam-dynamic-seedbox = {
        description = "Register MAM Dynamic Seedbox IP via VPN tunnel";
        after = ["podman-gluetun.service"];
        wants = ["podman-gluetun.service"];
        serviceConfig = {
          Type = "oneshot";
          LoadCredential = "mam-session-id:${config.age.secrets.mam-session-id.path}";
        };
        script = ''
          echo "Waiting for Gluetun to be ready..."
          timeout=120
          while [ $timeout -gt 0 ]; do
            if ${pkgs.curl}/bin/curl -sf --connect-timeout 5 --header @${gluetunHeaderFile} http://127.0.0.1:8000/v1/vpn/status >/dev/null 2>&1; then
              break
            fi
            sleep 2
            timeout=$((timeout - 2))
          done
          [ $timeout -le 0 ] && echo "Gluetun not ready, skipping MAM seedbox update" && exit 1

          echo "Registering MAM Dynamic Seedbox IP..."
          # The cookie goes in on stdin to a 0600 wgetrc, so no argv shows it.
          response=$(${pkgs.podman}/bin/podman exec -i gluetun sh -c '
            umask 077; rc=$(mktemp); read -r id
            printf "header = Cookie: mam_id=%s\n" "$id" > "$rc"
            wget --config="$rc" --quiet --content-on-error -O- https://t.myanonamouse.net/json/dynamicSeedbox.php 2>&1
            rm -f "$rc"' < "$CREDENTIALS_DIRECTORY/mam-session-id") || true
          echo "MAM response: $response"

          if ! echo "$response" | ${pkgs.gnugrep}/bin/grep -q '"Success":true'; then
            echo "MAM dynamic seedbox update FAILED"
            exit 1
          fi
          echo "MAM dynamic seedbox update succeeded"
        '';
      };

      qbittorrent-health-check = {
        description = "qBittorrent-nox and Gluetun health check";
        after = [
          "podman-gluetun.service"
          "podman-qbittorrent-nox.service"
        ];
        wants = [
          "podman-gluetun.service"
          "podman-qbittorrent-nox.service"
        ];
        serviceConfig = {
          Type = "oneshot";
          DynamicUser = true;
          RuntimeDirectory = "qbittorrent-health-check";
          RuntimeDirectoryMode = "0700";
          LoadCredential = "gluetun-api-header:${gluetunHeaderFile}";
          # Sets QBIT_USER and QBIT_PASS; systemd reads it as root before the user drop.
          EnvironmentFile = config.age.secrets.qbittorrent-webui.path;
        };
        script = ''
          echo "Checking Gluetun VPN..."
          timeout=120
          while [ $timeout -gt 0 ]; do
            if ${pkgs.curl}/bin/curl -sf --connect-timeout 5 --header "@$CREDENTIALS_DIRECTORY/gluetun-api-header" http://127.0.0.1:8000/v1/vpn/status >/dev/null 2>&1; then
              echo "Gluetun is healthy"
              break
            fi
            sleep 2
            timeout=$((timeout - 2))
          done
          [ $timeout -le 0 ] && echo "Gluetun timeout" && exit 1

          echo "Checking qBittorrent-nox WebUI..."
          cookieJar="$RUNTIME_DIRECTORY/cookies"
          trap 'rm -f "$cookieJar"' EXIT

          loginStatus=$(${pkgs.curl}/bin/curl --silent --show-error \
            --output /dev/null --write-out '%{http_code}' \
            --cookie-jar "$cookieJar" \
            --header 'Referer: http://127.0.0.1:${toString serviceConfig.port}' \
            --data-urlencode "username=$QBIT_USER" \
            --data-urlencode "password=$QBIT_PASS" \
            http://127.0.0.1:${toString serviceConfig.port}/api/v2/auth/login)
          # qBittorrent 5.x answers a good login with 204 (older versions: 200).
          # A wrong password gives 401.
          if [ "$loginStatus" != 200 ] && [ "$loginStatus" != 204 ]; then
            echo "qBittorrent-nox authentication failed (HTTP $loginStatus)"
            exit 1
          fi

          version=$(${pkgs.curl}/bin/curl --silent --show-error --fail \
            --cookie "$cookieJar" \
            --header 'Referer: http://127.0.0.1:${toString serviceConfig.port}' \
            http://127.0.0.1:${toString serviceConfig.port}/api/v2/app/version) || {
            echo "qBittorrent-nox API check failed"
            exit 1
          }
          [ -n "$version" ] || { echo "qBittorrent-nox returned an empty version"; exit 1; }
          echo "qBittorrent-nox is healthy ($version)"

          echo "Both Gluetun and qBittorrent-nox are healthy"
        '';
      };
    };

    timers = {
      mam-dynamic-seedbox = {
        description = "Periodic MAM Dynamic Seedbox IP refresh";
        wantedBy = ["timers.target"];
        timerConfig = {
          OnBootSec = "5min";
          OnUnitActiveSec = "70min";
          Unit = "mam-dynamic-seedbox.service";
        };
      };

      qbittorrent-health-check = {
        description = "Periodic health check for qBittorrent stack";
        wantedBy = ["timers.target"];
        timerConfig = {
          OnBootSec = "10min";
          OnUnitActiveSec = "30min";
          Unit = "qbittorrent-health-check.service";
        };
      };
    };
  };

  virtualisation.oci-containers.containers = {
    gluetun = {
      image = "docker.io/qmcgaw/gluetun:latest";
      # Weekly podman-auto-update pulls new images only for labelled containers.
      labels = {"io.containers.autoupdate" = "registry";};
      autoStart = true;
      extraOptions = [
        "--cap-add=NET_ADMIN"
        "--device=/dev/net/tun:/dev/net/tun"
        "--add-host=prowlarr.home:${constants.network.staticIP}"
        "--add-host=prowlarr:${constants.network.staticIP}"
      ];
      volumes = ["/var/lib/gluetun:/gluetun"];
      # OPENVPN_* for the tunnel; QBIT_* for the port-forward hook below.
      environmentFiles = [
        config.age.secrets.protonvpn-openvpn.path
        config.age.secrets.qbittorrent-webui.path
      ];

      environment = {
        VPN_SERVICE_PROVIDER = "protonvpn";
        VPN_TYPE = "openvpn";
        UPDATER_PERIOD = "24h";
        UPDATER_VPN_SERVICE_PROVIDERS = "protonvpn";
        PORT_FORWARD_ONLY = "on"; # Filter to only P2P servers
        SERVER_CITIES = "Los Angeles, San Jose, Seattle";
        SERVER_COUNTRIES = "United States";
        VPN_PORT_FORWARDING = "on";
        VPN_PORT_FORWARDING_PROVIDER = "protonvpn";

        VPN_PORT_FORWARDING_UP_COMMAND = ''
          /bin/sh -c '
          until wget --quiet --spider http://127.0.0.1:${toString serviceConfig.port}/api/v2/app/version; do
            echo "Waiting for qBittorrent on port {{PORTS}}"
            sleep 5
          done
          echo "qBittorrent ready, setting port {{PORTS}}"
          wget --quiet --save-cookies /tmp/qbt-cookies.txt --keep-session-cookies \
            --post-data="username=$QBIT_USER&password=$QBIT_PASS" \
            http://127.0.0.1:${toString serviceConfig.port}/api/v2/auth/login
          wget --quiet --load-cookies /tmp/qbt-cookies.txt --header="Content-Type: application/x-www-form-urlencoded" \
            --post-data="json={\"listen_port\":{{PORTS}}}" \
            http://127.0.0.1:${toString serviceConfig.port}/api/v2/app/setPreferences
          rm -f /tmp/qbt-cookies.txt
          echo "Port {{PORTS}} set successfully"
          '
        '';

        VPN_PORT_FORWARDING_DOWN_COMMAND = ''
          /bin/sh -c '
          if [ -f /tmp/qbt-port-set.pid ]; then
            kill $(cat /tmp/qbt-port-set.pid) 2>/dev/null || true
            rm -f /tmp/qbt-port-set.pid
          fi
          '
        '';

        FIREWALL_OUTBOUND_SUBNETS = constants.network.subnet;
        TZ = config.time.timeZone;
        DOT_PROVIDERS = "cloudflare";
        LOG_LEVEL = "info";
      };

      ports = [
        "${toString serviceConfig.port}:${toString serviceConfig.port}/tcp"
        # Control server: host only. Only host scripts call it.
        "127.0.0.1:8000:8000/tcp"
      ];
    };

    qbittorrent-nox = {
      image = "docker.io/qbittorrentofficial/qbittorrent-nox:latest";
      labels = {"io.containers.autoupdate" = "registry";};
      autoStart = true;
      dependsOn = ["gluetun"];
      extraOptions = [
        "--network=container:gluetun"
        "--group-add=980"
      ];
      volumes = [
        "/var/lib/${qbtUser}:/config"
        "/data/media:/data/media"
      ];
      environment = {
        QBT_LEGAL_NOTICE = "confirm";
        QBT_VERSION = "latest";
        QBT_WEBUI_PORT = toString serviceConfig.port;
        PUID = toString serviceConfig.uid;
        PGID = toString serviceConfig.gid;
        TZ = config.time.timeZone;
      };
    };
  };
}
