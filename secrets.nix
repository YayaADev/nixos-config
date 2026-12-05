{envVars, ...}: let
  user = envVars.userKey;

  nixos-cm3588 = envVars.hostKey;

  allKeys = [
    user
    nixos-cm3588
  ];
in {
  "secrets/tailscale-authkey.age".publicKeys = allKeys;
  "secrets/cloudflared-creds.age".publicKeys = allKeys;
  "secrets/webdav-htpasswd.age".publicKeys = allKeys;
  "secrets/playit-secret.age".publicKeys = allKeys;
}
