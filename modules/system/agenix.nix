_: let
  secretsDir = "/home/nixos/nixos-config/secrets"; # not nix friendly cuz its hard coded to my path, nix wants me to do smth with flakes
in {
  age.secrets = {
    tailscale-authkey = {
      file = "${secretsDir}/tailscale-authkey.age";
      owner = "root";
      group = "root";
      mode = "0400";
    };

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

    # playitd runs as a DynamicUser and reads this via systemd LoadCredential,
    # so root-only is correct.
    playit-secret = {
      file = "${secretsDir}/playit-secret.age";
      owner = "root";
      group = "root";
      mode = "0400";
    };
  };
}
