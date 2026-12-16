_: {
  services.prowlarr = {
    enable = true;
    openFirewall = false;
  };

  systemd.services.prowlarr.serviceConfig = {
    User = "prowlarr";
    Group = "prowlarr";
  };

  # No tmpfiles rule: DynamicUser + StateDirectory make /var/lib/prowlarr a
  # systemd-owned symlink, so a "d" rule fails on every run.
}
