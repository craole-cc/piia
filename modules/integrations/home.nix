# Home Manager module for the craole-cc Pi distribution.
{mkArgs}: {
  config,
  pkgs,
  ...
} @ extraArgs: let
  args = mkArgs ({inherit pkgs;} // extraArgs);
  inherit (args) lix paths;
  packages = import paths.packages args;

  inherit (lix.attrsets.construction) nameValuePair optionalAttrs;
  inherit (lix.attrsets.transformation) mapAttrs';
  inherit (lix.modules.construction) mkIf mkMerge;
  inherit (lix.packages.construction) hiPrio;

  cfg = config.programs.pi;
in {
  imports = [paths.modules.default];

  config = {
    #?> Module arguments stay outside mkIf: the imported core modules need them
    #?> to evaluate their defaults even when `enable` is false.
    _module.args = {
      inherit lix;
      inherit (packages) pi;
    };

    home = mkIf cfg.enable {
      packages = [
        cfg.package
        (hiPrio cfg.finalPackage)
      ];

      file = mkMerge [
        (optionalAttrs (cfg.settingsJson != null) {
          ".pi/agent/settings.json".text = cfg.settingsJson;
        })
        (optionalAttrs (cfg.modelsJson != null) {
          ".pi/agent/models.json".text = cfg.modelsJson;
        })
        (optionalAttrs (cfg.instructions != null) {
          ".pi/agent/AGENTS.md".text = cfg.instructions;
        })
        (mapAttrs' (
            name: source:
              nameValuePair ".pi/agent/extensions/${name}" {
                inherit source;
                force = true;
              }
          )
          cfg.extensions)
        (mapAttrs' (
            name: source:
              nameValuePair ".pi/agent/skills/${name}" {
                inherit source;
                force = true;
              }
          )
          cfg.skills)
      ];
    };
  };
}
