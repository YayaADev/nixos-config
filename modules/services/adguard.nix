# Adguard wiki https://wiki.nixos.org/wiki/Adguard_Home
{
  constants,
  lib,
  ...
}: let
  serviceConfig = constants.services.adguard;

  # Stable filter ID from the URL hash. AdGuard stores each list as
  # data/filters/<id>.txt. Without a fixed ID, AdGuard makes a new ID and a new
  # file on each restart, and never deletes the old files.
  withStableId = filter:
    filter
    // {
      id = lib.fromHexString (builtins.substring 0 7 (builtins.hashString "sha256" filter.url));
    };

  filters = map withStableId [
    {
      enabled = true;
      url = "https://adguardteam.github.io/AdGuardSDNSFilter/Filters/filter.txt";
      name = "AdGuard DNS filter";
    }
    {
      enabled = true;
      url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt";
      name = "AdGuard Base filter";
    }
    {
      enabled = true;
      url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_3.txt";
      name = "AdGuard Tracking Protection filter";
    }
    {
      enabled = true;
      url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_9.txt";
      name = "Malware Blocklist";
    }
    {
      enabled = true;
      url = "https://raw.githubusercontent.com/badmojr/1Hosts/master/Lite/adblock.txt";
      name = "1Hosts (Lite)";
    }
    {
      enabled = true;
      url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/multi.txt";
      name = "Hagezi Personal DNS Blocklist";
    }
    {
      enabled = true;
      url = "https://easylist.to/easylist/easyprivacy.txt";
      name = "EasyPrivacy";
    }
    # DoH/DoT servers only. Do not use the doh-vpn-proxy-bypass variant:
    # it blocks tailscale.com and VPN providers (breaks Tailscale and Gluetun).
    {
      enabled = true;
      url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/doh.txt";
      name = "HaGeZi Encrypted DNS Bypass";
    }
    {
      enabled = true;
      url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/native.samsung.txt";
      name = "HaGeZi Samsung Native Tracker";
    }
  ];

  # File names that AdGuard must keep. The pre-start cleanup deletes all others.
  keepFiles = lib.concatMapStringsSep " " (filter: "${toString filter.id}.txt") filters;
in {
  services.adguardhome = {
    enable = true;
    mutableSettings = true;
    settings = {
      http = {
        address = "0.0.0.0:${toString serviceConfig.port}";
        trusted_proxies = [
          "127.0.0.1"
          "::1"
        ];
      };
      # DNS configuration
      dns = {
        bind_hosts = ["0.0.0.0"];
        port = 53;
        # Encrypted upstreams: the ISP cannot read or change DNS queries.
        upstream_dns = [
          "https://dns.quad9.net/dns-query"
          "tls://dns.quad9.net"
        ];
        # Used only when all upstreams fail.
        fallback_dns = [
          "https://dns.mullvad.net/dns-query"
        ];
        # Resolves the upstream hostnames above. Quad9 instead of Google.
        bootstrap_dns = [
          "9.9.9.9"
          "149.112.112.112"
        ];
        cache_size = 4194304;
        # Serve expired cache entries while refresh runs. Faster replies,
        # so clients change less often to the secondary DNS on the Deco.
        cache_optimistic = true;
        upstream_mode = "load_balance";
        enable_dnssec = true;
        # Off: the server is not reachable from the internet. A limit drops
        # queries in bursts, and clients then use the secondary DNS on the Deco.
        ratelimit = 0;
      };

      filtering = {
        protection_enabled = true;
        filtering_enabled = true;
        # Off: sends domain hash prefixes to AdGuard. Quad9 already blocks malware.
        safebrowsing_enabled = false;
        filters_update_interval = 24;

        rewrites = [
          {
            domain = "*.home";
            answer = constants.network.staticIP;
            enabled = true;
          }
        ];
      };

      inherit filters;

      querylog = {
        enabled = true;
        interval = "24h";
        size_memory = 1000;
        ignored = [];
      };

      statistics = {
        enabled = true;
        interval = "24h";
        ignored = [];
      };
    };
  };

  # Delete filter files that do not belong to a current filter (old IDs and
  # removed lists). Runs after the module's own pre-start config merge.
  systemd.services.adguardhome.preStart = lib.mkAfter ''
    filters_dir="$STATE_DIRECTORY/data/filters"
    if [ -d "$filters_dir" ]; then
      for file in "$filters_dir"/*.txt; do
        [ -e "$file" ] || continue
        case " ${keepFiles} " in
          *" ''${file##*/} "*) ;;
          *) rm -f -- "$file" ;;
        esac
      done
    fi
  '';

  # Firewall
  networking.firewall = {
    allowedTCPPorts = [53];
    allowedUDPPorts = [53];
  };
}
