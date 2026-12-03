{
  config,
  lix,
  pkgs,
  paths,
  system ? pkgs.stdenv.hostPlatform.system,
  ...
} @ moduleArgs: let
  dom = "programs";
  mod = "pi";
  cfg = config.${dom}.${mod};

  inherit (lix.attrsets.aggregation) recursiveUpdate;
  inherit (lix.attrsets.construction) optionalAttrs;
  inherit (lix.filesystem.construction) makeBinPath;
  inherit (lix.filesystem.construction) mkPath;
  inherit (lix.generators.construction) toJSON;
  inherit (lix.lists.construction) optional;
  inherit (lix.lists.transformation) filter;
  inherit (lix.options.construction) mkEnableOption mkOption;
  inherit (lix.packages.predicates) isRuntimeSpec;
  inherit (lix.packages.resolution) specSource;
  inherit (lix.packages.sets) base;
  inherit (lix.strings.aggregation) concatStringsSep;
  inherit (lix.strings.construction) optionalString;
  inherit (lix.strings.predicates) isString;
  inherit (lix.strings.transformation) escapeShellArg escapeShellArgs;
  inherit (lix.types.combinators) attrsOf enum listOf nullOr oneOf;
  inherit (lix.types.primitives) package path str;

  credential = let
    files = escapeShellArgs cfg.environment.credentialFiles;
    prefixes = concatStringsSep "|" (
      map escapeShellArg cfg.environment.credentialPrefixes
    );
  in {
    inherit files prefixes;
    prologue =
      if cfg.environment.credentialPrefixes == []
      then ''
        set -a
        for pattern in ${files}; do
          for candidate in $pattern; do
            [ -f "$candidate" ] && . "$candidate"
          done
        done
        set +a
      ''
      else ''
        for pattern in ${files}; do
          for candidate in $pattern; do
            [ -f "$candidate" ] || continue
            while IFS='=' read -r key _value; do
              case "$key" in
                ""|\#*) continue ;;
              esac
              case "''${key%%_*}" in
                ${prefixes}) export "$key" ;;
              esac
            done < "$candidate"
          done
        done
      '';
  };

  pin = name: version:
    if version == null
    then name
    else "${name}@${version}";

  #> Nix-built plugins: each file under `packages/plugins/` is one entry.
  #? Imported directly rather than through `packagesFor`: that route also
  #? evaluates `pi.nix`, which needs a Pi input this module does not.
  built = (import (paths.packages + "/plugins") {inherit lix pkgs;}).plugins;

  pluginPackages =
    optional cfg.plugins.remote.enable cfg.plugins.remote.package
    ++ optional cfg.plugins.durable.enable cfg.plugins.durable.package;

  #> `extra` pins apply to raw strings only; derivations resolve to store paths.
  resolveSpec = spec:
    if isString spec && cfg.plugins.extra ? ${spec}
    then pin spec cfg.plugins.extra.${spec}
    else specSource spec;

  #> Pi fetches `npm:`, `git:` and URL specs at runtime, outside the lockfile.
  #> Refuse them at evaluation time unless the host opts in.
  runtime = filter isRuntimeSpec cfg.packages;
  guard = value:
    if cfg.plugins.runtime.allow || runtime == []
    then value
    else
      throw ''
        programs.pi.packages contains specs that Pi would install at runtime:
          ${concatStringsSep ", " (map specSource runtime)}
        Package them under packages/plugins/, pass a derivation, or set
        programs.pi.plugins.runtime.allow = true.
      '';

  settings = guard (recursiveUpdate cfg.settings (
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
    (cfg.packages != [] || pluginPackages != [])
    {
      packages =
        map (
          name:
            if cfg.plugins.extra ? ${name}
            then pin name cfg.plugins.extra.${name}
            else name
        )
        cfg.packages
        ++ pluginPackages;
    }
    // optionalAttrs
    (cfg.packages != [] || pluginPackages != [])
    {
      packages =
        map
        (resolveSpec cfg.packages)
        ++ map specSource pluginPackages;
    }
  ));

  cliFlags = concatStringsSep " " (
    optional (cfg.defaults.provider != null)
    "--provider ${escapeShellArg cfg.defaults.provider}"
    ++ optional (cfg.defaults.model != null)
    "--model ${escapeShellArg cfg.defaults.model}"
  );

  relayExport = optionalString (cfg.plugins.remote.relayUrl != null) ''
    export REMOTE_PI_RELAY=${escapeShellArg cfg.plugins.remote.relayUrl}
  '';
in {
  options.${dom}.${mod} = {
    enable = mkEnableOption "Pi distribution for this host";

    package = mkOption {
      type = package;
      default = let
        input = moduleArgs.${mod}.input or null;
      in
        if input != null
        then input.packages.${system}.default
        else
          pkgs.pi or (throw ''
            programs.pi.package is not set and `pkgs.pi` is unavailable.
            Either:
              - name the input `piia` or `pi` in your flake, or
              - enable `piia`'s overlay so `pkgs.pi` exists, or
              - set `programs.pi.package` explicitly.
          '');
      defaultText = "inputs.{piia,pi}.packages.\${system}.default, or pkgs.pi";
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
      type = listOf (oneOf [package str]);
      default = [];
      description = ''
        Pi package specs: derivations (preferred), local paths, or raw runtime
        specs such as `npm:remote-pi@0.7.0`. Raw runtime specs are refused
        unless `plugins.runtime.allow` is set.
      '';
    };

    plugins = {
      remote = {
        enable = mkEnableOption "remote-pi mobile access through the community relay";

        package = mkOption {
          type = package;
          default = built.remote;
          defaultText = "packages/plugins/remote.nix";
          description = "Nix-built remote-pi package, referenced by store path in settings.json.";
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

      durable = {
        enable = mkEnableOption "pi-durable-harness crash recovery";

        package = mkOption {
          type = package;
          default = built.remote;
          defaultText = "packages/plugins/durable.nix";
          description = "Nix-built pi-durable package, referenced by store path in settings.json.";
        };

        runtime.allow = mkEnableOption ''
          Permit package specs that Pi installs at runtime (`npm:`, `git:`,
          URLs). These bypass the flake lockfile and are not reproducible.
        '';
      };

      extra = mkOption {
        type = attrsOf str;
        default = {};
        example = {"some-plugin" = "1.2.3";};
        description = ''
          Ad-hoc package pins by name, applied to matching entries in
          `programs.pi.packages`. Entries absent from this map are written
          verbatim.
        '';
      };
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

    environment = {
      packages = mkOption {
        type = listOf package;
        default = base pkgs;
        defaultText = "lix.packageSets.base pkgs";
        description = "CLI packages available on PATH for Pi and its extensions.";
      };

      extraPackages = mkOption {
        type = listOf package;
        default = [];
        description = "Packages appended to `environment.packages` without replacing the default set.";
      };

      credentialFiles = mkOption {
        type = listOf str;
        default = ["$HOME/.pi/agent/.env"];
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
    finalPackage = pkgs.writeShellScriptBin "pi" ''
      ${credential.prologue}
      ${relayExport}
      export PATH=${
        makeBinPath (with cfg.environment; (packages ++ extraPackages))
      }:$PATH
      exec ${mkPath cfg.package ["bin" "pi"]} ${cliFlags} "$@"
    '';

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
