{pkgs, ...}: {
  services.netdata = {
    enable = true;
    package = pkgs.netdata.override {withCloudUi = true;};
    config = {
      global = {
        "memory mode" = "dbengine";
        "page cache size" = 32;
      };
      # Explicit size and time per tier. The legacy key
      # "dbengine multihost disk space" capped only tier 0, turned off the
      # default retention times, and left tiers 1 and 2 at 1 GiB each.
      # Setting any size also turns off the default times, so set both.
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
