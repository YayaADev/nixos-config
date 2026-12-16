{
  pkgs,
  inputs,
  ...
}: let
  grammar-quiz = pkgs.buildNpmPackage {
    pname = "grammar-quiz";
    version = "1.0.0";
    src = inputs.grammar-quiz;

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


      runHook postInstall
    '';

    nativeBuildInputs = [pkgs.makeWrapper];

    meta = {
      description = "On-demand grammar quiz with spaced repetition";
    };
  };

  dataDir = "/var/lib/grammar-quiz";
  vaultPath = "/home/nixos/obsidian/Obsidian Vault";
  geminiApiKeyFile = "/home/nixos/.config/grammar-quiz/gemini-api-key";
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
      GEMINI_API_KEY_FILE = geminiApiKeyFile;
      GEMINI_MODEL = "gemini-3.8-flash";
    };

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

  networking.firewall.allowedTCPPorts = [port];
}
