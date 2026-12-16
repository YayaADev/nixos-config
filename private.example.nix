# Shape of ~/nixos-private/default.nix, the `private` flake input. Placeholders only.
{
  network = {
    staticIP = "<host-lan-ip>";
    subnet = "<lan-cidr>";
    interface = "<nic-name>";
  };
  sshKeys = ["<ssh-public-key>"];
  # Recipients in ~/nixos-private/agenix-rules.nix.
  agenixRecipients = {
    user = "<your-ssh-public-key>";
    host = "<contents of /etc/ssh/ssh_host_ed25519_key.pub>";
  };
  cloudflaredTunnelId = "<tunnel-uuid>";
  domain = "<your-domain>";
  syncthing.booxDeviceId = "<syncthing-device-id>";
  minecraftWhitelist = {"<username>" = "<uuid>";};
}
