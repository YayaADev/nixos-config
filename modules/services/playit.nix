{config, ...}: {
  # playit.gg tunnel: public Minecraft address without port forwarding.
  # Tunnel-to-port mapping lives on playit.gg.
  services.playit = {
    enable = true;
    secretPath = config.age.secrets.playit-secret.path;
  };
}
