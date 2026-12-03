{
  config,
  lix,
  pkgs,
  ...
} @ moduleArgs: let
  dom = "programs";
  mod = "pi";
  cfg = config.${dom}.${mod};

  inherit (lix.attrsets.aggregation) recursiveUpdate;
  inherit (lix.attrsets.construction) optionalAttrs;
  inherit (lix.lists.construction) optional;
  inherit (lix.strings.construction) optionalString;
  inherit (lix.options.construction) mkEnableOption mkOption;
  inherit (lix.packages.access) makeBinPath;
  inherit (lix.strings.aggregation) concatStringsSep;
  inherit (lix.strings.construction) toJSON;
  inherit (lix.strings.transformation) escapeShellArg escapeShellArgs;
  inherit (lix.types.combinators) attrsOf enum listOf nullOr;
  inherit (lix.types.primitives) package path str;

  #> `pi` is injected via `_module.args` when this module is evaluated
  #> through `lib.mkArgs` or `packages/pi.nix`. When imported directly by a
  #> consumer, it may be absent; fall back to the overlay-provided `pkgs.pi`.
  piInput = moduleArgs.pi or null;
  defaultPackage =
    if piInput != null
    then piInput.packages.${pkgs.stdenv.hostPlatform.system}.default
    else
      pkgs.pi or (throw ''
        programs.pi.package is not set and `pkgs.pi` is unavailable.
        Either enable the flake overlay or set `programs.pi.package` explicitly.
      '');

  remotePackage =
    if cfg.remote.version == null
    then "npm:remote-pi"
    else "npm:remote-pi@${cfg.remote.version}";

  settings = recursiveUpdate cfg.settings (
    optionalAttrs (cfg.defaults.provider != null) {
      defaultProvider = cfg.defaults.provider;
    }
    // optionalAttrs (cfg.defaults.model != null) {
      defaultModel = cfg.defaults.model;
    }
    // optionalAttrs (cfg.defaults.thinkingLevel != null) {
      defaultThinkingLevel = cfg.defaults.thinkingLevel;
    }
    // optionalAttrs
    (cfg.packages != [] || cfg.remote.enable)
    {
      packages =
        cfg.packages
        ++ optional cfg.remote.enable remotePackage;
    }
  );

  #> `set -a` exports every variable in the sourced files. When
  #> `environment.credentialPrefixes` is non-empty, only variables matching
  #> those prefixes are exported; everything else is sourced in a subshell
  #> so it never reaches the Pi process.
  credentialPrologue =
    if cfg.environment.credentialPrefixes == []
    then ''
      set -a
      for pattern in ${escapeShellArgs cfg.environment.credentialFiles}; do
        for candidate in $pattern; do
          [ -f "$candidate" ] && . "$candidate"
        done
      done
      set +a
    ''
    else let
      prefixTest = concatStringsSep " " (
        map (prefix: ''"''${var%%_*}" = ${escapeShellArg prefix}'') cfg.environment.credentialPrefixes
      );
    in ''
      for pattern in ${escapeShellArgs cfg.environment.credentialFiles}; do
        for candidate in $pattern; do
          [ -f "$candidate" ] || continue
          while IFS='=' read -r key _value; do
            case "$key" in
              ""|\#*) continue ;;
            esac
            case "''${key%%_*}" in
              ${concatStringsSep "|" (map escapeShellArg cfg.environment.credentialPrefixes)}) export "$key" ;;
            esac
          done < "$candidate"
        done
      done
    '';

  cliFlags = concatStringsSep " " (
    optional (cfg.defaults.provider != null)
    "--provider ${escapeShellArg cfg.defaults.provider}"
    ++ optional (cfg.defaults.model != null)
    "--model ${escapeShellArg cfg.defaults.model}"
  );

  relayExport = optionalString (cfg.remote.relayUrl != null) ''
    export REMOTE_PI_RELAY=${escapeShellArg cfg.remote.relayUrl}
  '';

  finalPackage = pkgs.writeShellScriptBin "pi" ''
    ${credentialPrologue}
    ${relayExport}
    export PATH=${makeBinPath cfg.environment.packages}:$PATH
    exec ${cfg.package}/bin/pi ${cliFlags} "$@"
  '';
in {
  options.${dom}.${mod} = {
    enable = mkEnableOption "Pi distribution for this host";

    package = mkOption {
      type = package;
      default = defaultPackage;
      defaultText = "inputs.pi.packages.\${pkgs.stdenv.hostPlatform.system}.default, or pkgs.pi";
      description = "Upstream Pi package to wrap.";
    };

    settings = mkOption {
      type = attrsOf (pkgs.formats.json {}).type;
      default = {};
      description = "Additional Pi settings, merged into settings.json.";
    };

    defaults = {
      provider = mkOption {
        type = nullOr str;
        default = null;
        description = "Startup provider, rendered as defaultProvider.";
      };

      model = mkOption {
        type = nullOr str;
        default = null;
        description = "Startup model ID, rendered as defaultModel.";
      };

      thinkingLevel = mkOption {
        type = nullOr (enum [
          "off"
          "minimal"
          "low"
          "medium"
          "high"
          "xhigh"
          "max"
        ]);
        default = null;
        description = "Startup thinking level, rendered as defaultThinkingLevel.";
      };
    };

    packages = mkOption {
      type = listOf str;
      default = [];
      description = ''
        Pi package declarations written into settings.json, for example
        `npm:remote-pi@0.7.0`. Pi installs and reconciles these at startup
        and on `/reload`; a failed install warns and is retried later.
      '';
    };

    extensions = mkOption {
      type = attrsOf path;
      default = {};
      description = "Pi extensions, keyed by file name, linked into extensions/ of the agent directory.";
    };

    skills = mkOption {
      type = attrsOf path;
      default = {};
      description = "Pi skills, keyed by name, each a directory containing SKILL.md.";
    };

    instructions = mkOption {
      type = nullOr str;
      default = null;
      description = "Text for AGENTS.md in the agent directory. Null writes nothing.";
    };

    models = mkOption {
      type = attrsOf (pkgs.formats.json {}).type;
      default = {};
      description = "Custom provider definitions rendered as models.json.";
    };

    remote = {
      enable = mkEnableOption "Mobile remote access through the remote-pi package";

      version = mkOption {
        type = nullOr str;
        default = "0.7.0";
        description = ''
          Pinned remote-pi version. Null floats to the latest release, which
          trades reproducibility for automatic updates.
        '';
      };

      relayUrl = mkOption {
        type = nullOr str;
        default = null;
        description = ''
          Relay URL in http(s):// form, exported as REMOTE_PI_RELAY so the
          extension prefers it over the community relay. Self-host the relay
          for anything sensitive: a relay operator can read routed plaintext.
        '';
      };
    };

    environment = {
      packages = mkOption {
        type = listOf package;
        default = [
          pkgs.ripgrep
          pkgs.fd
          pkgs.git
        ];
        defaultText = "with pkgs;[ ripgrep fd git ]";
        description = "CLI packages available on PATH for Pi and its extensions.";
      };

      credentialFiles = mkOption {
        type = listOf str;
        default = [
          "$HOME/.pi/agent/.env"
        ];
        defaultText = ''[ "$HOME/.pi/agent/.env" ]'';
        description = ''
          Ordered dotenv paths or glob patterns sourced before Pi starts.
          Later files override earlier values; glob matches expand in shell
          order and missing files are skipped.
        '';
      };

      credentialPrefixes = mkOption {
        type = listOf str;
        default = [];
        example = ["ANTHROPIC" "OPENAI" "PI"];
        description = ''
          When non-empty, only variables whose name starts with one of these
          prefixes (up to the first underscore) are exported. Defaults to
          exporting every variable, matching `set -a` semantics.
        '';
      };
    };

    finalPackage = mkOption {
      type = package;
      readOnly = true;
      description = "Wrapped Pi package with credentials, environment, and startup flags applied.";
    };

    settingsJson = mkOption {
      type = nullOr str;
      readOnly = true;
      description = "Rendered settings.json content, or null when there is nothing to write.";
    };

    modelsJson = mkOption {
      type = nullOr str;
      readOnly = true;
      description = "Rendered models.json content, or null when there is nothing to write.";
    };
  };

  config.${dom}.${mod} = {
    inherit finalPackage;

    settingsJson =
      if settings == {}
      then null
      else toJSON settings;

    modelsJson =
      if cfg.models == {}
      then null
      else toJSON cfg.models;
  };
}
