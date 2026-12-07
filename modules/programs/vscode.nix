{
  lib,
  pkgs,
  ...
}: {
  # === VS CODE REMOTE SSH SUPPORT ===
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      curl
      openssl
      gitMinimal
      nodejs_22
      python3
      zlib
      krb5
      libsecret
    ];
  };

  # Auto-fix systemd service for VS Code Server
  systemd.user.services.auto-fix-vscode-server = {
    description = "Automatically fix VS Code server";
    serviceConfig = {
      ExecStart = "${pkgs.writeShellScript "auto-fix-vscode-server" ''
        set -euo pipefail
        PATH=${
          lib.makeBinPath (
            with pkgs; [
              coreutils
              inotify-tools
              findutils
            ]
          )
        }

        nodePath="${pkgs.nodejs_22}/bin/node"
        bin_dir="$HOME/.vscode-server/bin"

        [[ -e "$bin_dir" ]] && \
        find "$bin_dir" -mindepth 2 -maxdepth 2 -name node -type f -exec ln -sfT "$nodePath" {} \; || \
        mkdir -p "$bin_dir"

        while IFS=: read -r bin_dir event; do
          if [[ $event == 'CREATE,ISDIR' ]]; then
            touch "$bin_dir/node"
            inotifywait -qq -e DELETE_SELF "$bin_dir/node"
            ln -sfT "$nodePath" "$bin_dir/node"
          elif [[ $event == DELETE_SELF ]]; then
            exit 0
          fi
        done < <(inotifywait -q -m -e CREATE,ISDIR -e DELETE_SELF --format '%w%f:%e' "$bin_dir")
      ''}";
      Restart = "always";
      RestartSec = "0";
    };
    wantedBy = ["default.target"];
  };

  # VS Code downloads a server (about 630M) per client release. Its own
  # 5-entry LRU fails in practice (microsoft/vscode#246885): 8 servers held
  # 4.4G on 2026-12-04. The official `code tunnel prune` reported success
  # here but deleted nothing, so this does what community scripts do: keep
  # the 2 newest servers in lru.json order, keep any server a process uses,
  # and delete the rest.
  systemd.services.prune-vscode-server = {
    description = "Delete old VS Code server versions";
    path = with pkgs; [coreutils jq procps];
    serviceConfig = {
      Type = "oneshot";
      User = "nixos";
    };
    script = ''
      set -euo pipefail
      servers=/home/nixos/.vscode-server/cli/servers
      keep=2
      [ -d "$servers" ] || exit 0

      # lru.json lists server names, most recently used first.
      kept=()
      if [ -f "$servers/lru.json" ]; then
        while IFS= read -r name; do
          [ "''${#kept[@]}" -lt "$keep" ] || break
          if [ -d "$servers/$name" ]; then kept+=("$name"); fi
        done < <(jq -r '.[]' "$servers/lru.json")
      fi

      for dir in "$servers"/Stable-*; do
        [ -d "$dir" ] || continue
        name=''${dir##*/}
        if [[ " ''${kept[*]} " == *" $name "* ]]; then
          echo "keep (recent): $name"
        elif pgrep -u nixos -f -- "$dir/" >/dev/null; then
          echo "keep (in use): $name"
        else
          echo "remove: $name"
          rm -rf -- "$dir"
        fi
      done
    '';
  };
  systemd.timers.prune-vscode-server = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "weekly";
      Persistent = true;
    };
  };
}
