{
  lib,
  constants,
  ...
}: let
  # First three octets of the host IP, e.g. "10.0.0.": the /24 the host is on.
  lanPrefix = lib.concatStringsSep "." (lib.take 3 (lib.splitString "." constants.network.staticIP)) + ".";
in {
  services.samba = {
    enable = true;
    openFirewall = true;

    settings = {
      global = {
        workgroup = "WORKGROUP";
        "server string" = "CM3588 NAS";
        "netbios name" = "CM3588NAS";
        security = "user";

        # Only allow the host's own /24 and loopback.
        "hosts allow" = "${lanPrefix} 127.0.0.1 localhost";
        "hosts deny" = "0.0.0.0/0";

        # Performance
        "use sendfile" = "yes";

        # macOS/iOS compatibility
        "vfs objects" = "catia fruit streams_xattr";
        "fruit:metadata" = "stream";
        "fruit:model" = "MacSamba";
      };

      # Single share
      files = {
        path = "/data/Files";
        browseable = "yes";
        "read only" = "no";
        "guest ok" = "no";
        "valid users" = "nixos";
        comment = "Files Share";
        "create mask" = "0664";
        "directory mask" = "0775";
        "force user" = "nixos";
        "force group" = "users";
      };
    };
  };

  # Makes your server show up in Windows/iOS network browser
  services.samba-wsdd = {
    enable = true;
    openFirewall = true;
  };

  networking.firewall = {
    allowedTCPPorts = [
      139
      445
    ];
    allowedUDPPorts = [
      137
      138
    ];
  };
}
