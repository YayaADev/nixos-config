_: {
  services.prowlarr = {
    enable = true;
    openFirewall = false;
  };

  systemd.services.prowlarr.serviceConfig = {
    User = "prowlarr";
    Group = "prowlarr";
  };

  # No tmpfiles rule for /var/lib/prowlarr on purpose. The unit runs with
  # DynamicUser=yes and StateDirectory=prowlarr, so systemd owns
  # /var/lib/private/prowlarr and symlinks /var/lib/prowlarr to it. A "d" rule
  # here can never apply and logs
  #   "/var/lib/prowlarr" already exists and is not a directory
  # on every tmpfiles run.
}
