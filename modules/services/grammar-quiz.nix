{pkgs, ...}: let
  grammar-quiz = pkgs.buildNpmPackage {
    pname = "grammar-quiz";
    version = "1.0.0";
    src = /home/nixos/grammar-quiz;

    npmDepsHash = "sha256-ZrM7tGoL3s7b5dau939ygMOcGZw0C95j+jDzMi9NUbc=";

    nodejs = pkgs.nodejs_22;

    npmBuildScript = "build";

    installPhase = ''
      runHook preInstall

      mkdir -p $out/lib/grammar-quiz
      cp -r dist $out/lib/grammar-quiz/
      cp -r dist-server $out/lib/grammar-quiz/
      cp -r node_modules $out/lib/grammar-quiz/
      cp package.json $out/lib/grammar-quiz/

      mkdir -p $out/bin
      makeWrapper ${pkgs.nodejs_22}/bin/node $out/bin/grammar-quiz-server \
        --add-flags "$out/lib/grammar-quiz/dist-server/server/index.js"

      makeWrapper ${pkgs.nodejs_22}/bin/node $out/bin/grammar-quiz-generate \
        --add-flags "$out/lib/grammar-quiz/dist-server/generate/generate-daily.js"

      runHook postInstall
    '';

    nativeBuildInputs = [pkgs.makeWrapper];

    meta = {
      description = "Daily grammar quiz with spaced repetition";
    };
  };

  dataDir = "/var/lib/grammar-quiz";
  vaultPath = "/home/nixos/obsidian/Obsidian Vault";
  port = 3141;
in {
  systemd.services.grammar-quiz = {
    description = "Grammar Quiz Web Server";
    after = ["network.target"];
    wantedBy = ["multi-user.target"];

    environment = {
      PORT = toString port;
      DATA_DIR = dataDir;
      NODE_ENV = "production";
      VAULT_PATH = vaultPath;
      HOME = "/home/nixos";
    };

    path = [pkgs.claude-code];

    serviceConfig = {
      Type = "simple";
      User = "nixos";
      Group = "users";
      ExecStart = "${grammar-quiz}/bin/grammar-quiz-server";
      Restart = "on-failure";
      RestartSec = "5s";
      StateDirectory = "grammar-quiz";
    };
  };

  systemd.timers.grammar-quiz-generate = {
    description = "Generate daily grammar quiz questions";
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "*-*-* 05:00:00";
      Persistent = true;
      RandomizedDelaySec = "5m";
    };
  };

  systemd.services.grammar-quiz-generate = {
    description = "Generate daily grammar quiz questions";

    environment = {
      DATA_DIR = dataDir;
      VAULT_PATH = vaultPath;
      HOME = "/home/nixos";
    };

    path = [pkgs.claude-code];

    serviceConfig = {
      Type = "oneshot";
      User = "nixos";
      Group = "users";
      ExecStart = "${grammar-quiz}/bin/grammar-quiz-generate";
      TimeoutStartSec = "300s";
    };
  };

  networking.firewall.allowedTCPPorts = [port];
}
