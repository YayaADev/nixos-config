{pkgs, ...}: {
  virtualisation = {
    containers.enable = true;
    podman = {
      enable = true;
      dockerCompat = true;
      defaultNetwork.settings.dns_enabled = false;
      autoPrune = {
        enable = true;
        flags = ["--all"];
        dates = "weekly";
      };
    };
    oci-containers.backend = "podman";
  };

  # Podman ships podman-auto-update.{service,timer}; enable the timer here.
  # The "" entry clears the shipped daily schedule, so it runs weekly.
  systemd.timers.podman-auto-update = {
    wantedBy = ["timers.target"];
    timerConfig.OnCalendar = ["" "Mon 02:00"];
  };

  systemd.timers.podman-network-prune = {
    description = "Prune unused podman networks weekly";
    timerConfig = {
      OnCalendar = "Sun 03:00";
      Persistent = true;
    };
    wantedBy = ["timers.target"];
  };

  systemd.services.podman-network-prune = {
    description = "Prune unused podman networks";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.podman}/bin/podman network prune -f";
    };
  };
}
