{
  lib,
  _module,
  imports,
  ...
}: {
  config,
  lix,
  ...
}: let
  inherit (lib.attrsets) mapAttrs' optionalAttrs nameValuePair;
  inherit (lib.modules) mkIf mkMerge;
  inherit (lib.meta) hiPrio;
  inherit (lix.filesystem.construction) mkPath;

  cfg = config.programs.pi;
  agentRoot = [".pi" "agent"];
in {
  inherit imports;

  config = {
    inherit _module;

    home = mkIf cfg.enable {
      packages = [
        cfg.package
        (hiPrio cfg.finalPackage)
      ];

      file = mkMerge [
        (optionalAttrs (cfg.settingsJson != null) {
          "${mkPath agentRoot "settings.json"}".text = cfg.settingsJson;
        })
        (optionalAttrs (cfg.modelsJson != null) {
          "${mkPath agentRoot "models.json"}".text = cfg.modelsJson;
        })
        (optionalAttrs (cfg.instructions != null) {
          "${mkPath agentRoot "AGENTS.md"}".text = cfg.instructions;
        })
        (
          mapAttrs' (
            name: source:
              nameValuePair (mkPath agentRoot ["extensions" name]) {
                inherit source;
                force = true;
              }
          )
          cfg.extensions
        )
        (
          mapAttrs' (
            name: source:
              nameValuePair (mkPath agentRoot ["skills" name]) {
                inherit source;
                force = true;
              }
          )
          cfg.skills
        )
      ];
    };
  };
}
