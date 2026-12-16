{
  config,
  constants,
  private,
  ...
}: {
  services.cloudflared = {
    enable = true;

    tunnels = {
      ${private.cloudflaredTunnelId} = {
        credentialsFile = config.age.secrets.cloudflared-creds.path;

        ingress = {
          "jellyfin.${private.domain}" = "http://localhost:${toString constants.services.jellyfin.port}";
          "requests.${private.domain}" = "http://localhost:${toString constants.services.jellyseerr.port}";
          "webdav.${private.domain}" = "http://localhost:${toString constants.services.webdav.port}";
          "blog.${private.domain}" = "http://localhost:${toString constants.services.blog.port}";
        };
        default = "http_status:404";
      };
    };
  };
}
