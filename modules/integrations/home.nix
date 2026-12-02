{
  inputs,
  nixpkgs,
}:
# Home Manager module for the craole-cc Pi distribution. Injected module
# arguments are closure values (flake inputs and plain paths), never derived
# from `config` or from the module system's own `pkgs`: resolving `pkgs` merges
# `_module.args`, so a contribution that needs `pkgs` would recurse.
let
  paths = {
    modules = ../default.nix;
    libraries = ../../libraries;
  };

  modules = import paths.modules {inherit inputs nixpkgs;};

  lix = import paths.libraries {
    inherit
      inputs
      paths
      nixpkgs
      ;
  };

  pi = {
    input = inputs.pi;
    overlay = inputs.pi.overlays.default;
    packages = inputs.pi.packages;
  };
in
  {
    config,
    pkgs,
    ...
  }: let
    inherit (lix.attrsets.construction) nameValuePair optionalAttrs;
    inherit (lix.attrsets.transformation) mapAttrs';
    inherit (lix.modules.construction) mkIf mkMerge;
    inherit (lix.packages.construction) hiPrio;

    cfg = config.programs.pi;
  in {
    imports = [modules.default];

    config = {
      _module.args = {
        inherit lix pi;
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
