{config, ...}: {
  services.recyclarr = {
    enable = true;
    user = "recyclarr";
    group = "recyclarr";
    schedule = "weekly";

    configuration = {
      radarr = {
        radarr_main = {
          base_url = "http://radarr.home";
          api_key._secret = config.age.secrets.radarr-api-key.path;
          quality_definition.type = "movie";

          quality_profiles = [
            {
              trash_id = "d1d67249d3890e49bc12e275d989a7e9";
              name = "HD Bluray + WEB";
              reset_unmatched_scores.enabled = false;
            }
            {
              trash_id = "64fb5f9858489bdac2af690e27c8f42f";
              name = "UHD Bluray + WEB";
              reset_unmatched_scores.enabled = false;
            }
          ];
        };
      };

      sonarr = {
        sonarr_main = {
          base_url = "http://sonarr.home";
          api_key._secret = config.age.secrets.sonarr-api-key.path;

          quality_definition.type = "series";

          custom_formats = [
            {
              trash_ids = [
                "3bc5f395426614e155e585a2f056cdf1" # Season Pack
              ];
              assign_scores_to = [
                {
                  name = "WEB-1080p";
                  score = 100;
                }
                {
                  name = "WEB-2160p";
                  score = 100;
                }
                {
                  name = "Remux-1080p - Anime";
                  score = 100;
                }
              ];
            }
          ];

          quality_profiles = [
            {
              trash_id = "72dae194fc92bf828f32cde7744e51a1";
              name = "WEB-1080p";
              reset_unmatched_scores.enabled = false;
            }
            {
              trash_id = "d1498e7d189fbe6c7110ceaabb7473e6";
              name = "WEB-2160p";
              reset_unmatched_scores.enabled = false;
            }
            {
              trash_id = "20e0fc959f1f1704bed501f23bdae76f";
              name = "Remux-1080p - Anime";
              reset_unmatched_scores.enabled = false;
            }
          ];
        };
      };
    };
  };
}
