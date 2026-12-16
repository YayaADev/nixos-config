{inputs, ...}: let
  secretsDir = "${inputs.private}/secrets";
  rootOnly = file: {
    file = "${secretsDir}/${file}";
    owner = "root";
    group = "root";
    mode = "0400";
  };
in {
  age.secrets = {
    tailscale-authkey = rootOnly "tailscale-authkey.age";

    cloudflared-creds = {
      file = "${secretsDir}/cloudflared-creds.age";
      owner = "cloudflared";
      group = "cloudflared";
      mode = "0400";
    };

    webdav-htpasswd = {
      file = "${secretsDir}/webdav-htpasswd.age";
      owner = "nginx";
      group = "nginx";
      mode = "0400";
    };

    # playitd runs as a DynamicUser and reads this via systemd LoadCredential.
    playit-secret = rootOnly "playit-secret.age";

    # QBIT_USER/QBIT_PASS: qbit-manage, the health check, and the gluetun port hook.
    qbittorrent-webui = rootOnly "qbittorrent-webui.env.age";
    # OPENVPN_USER/OPENVPN_PASSWORD for gluetun, read by podman --env-file.
    protonvpn-openvpn = rootOnly "protonvpn-openvpn.env.age";
    mam-session-id = rootOnly "mam-session-id.age";
    # Raw keys: recyclarr (LoadCredential) and unpackerr (filepath: mount).
    radarr-api-key = rootOnly "radarr-api-key.age";
    sonarr-api-key = rootOnly "sonarr-api-key.age";
  };
}
