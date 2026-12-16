{constants, ...}: let
  serviceConfig = constants.services.flaresolverr;
in {
  services.flaresolverr = {
    enable = true;
    openFirewall = false;
    inherit (serviceConfig) port;
  };

  systemd.services.flaresolverr.serviceConfig = {
    User = "flaresolverr";
    Group = "flaresolverr";
    RuntimeDirectory = "flaresolverr";
    StateDirectory = "flaresolverr";
  };

  # No tmpfiles rule: DynamicUser + StateDirectory make /var/lib/flaresolverr
  # a systemd-owned symlink to /var/lib/private/flaresolverr.
}
