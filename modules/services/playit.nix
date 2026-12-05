{config, ...}: {
  # playit.gg tunnel: gives friends a public address (e.g. xyz.joinmc.link)
  # for the Minecraft server without port forwarding or a VPN.
  # Tunnel -> local port mapping is configured on playit.gg, not here.
  # Module: github:pedorich-n/playit-nixos-module (flake input).
  services.playit = {
    enable = true;
    secretPath = config.age.secrets.playit-secret.path;
  };
}
