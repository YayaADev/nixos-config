{pkgs, ...}: {
  services.netdata = {
    enable = true;
    package = pkgs.netdata.override {withCloudUi = true;};
    config = {
      global = {
        "memory mode" = "dbengine";
        "page cache size" = 32;
      };
      # Set size and time per tier: any size setting turns off default times.
      db = {
        "storage tiers" = 3;
        "dbengine tier 0 retention size" = "256MiB";
        "dbengine tier 0 retention time" = "14d";
        "dbengine tier 1 retention size" = "256MiB";
        "dbengine tier 1 retention time" = "3mo";
        "dbengine tier 2 retention size" = "256MiB";
        "dbengine tier 2 retention time" = "2y";
      };
    };
  };
}
