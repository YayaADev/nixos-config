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

  # No tmpfiles rule for /var/lib/flaresolverr, same reason as prowlarr:
  # DynamicUser=yes plus StateDirectory makes it a symlink to
  # /var/lib/private/flaresolverr, which systemd creates and owns.
}
