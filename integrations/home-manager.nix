# Home Manager module for the craole-cc Pi distribution. Consumed as
# `inputs.pi.homeManagerModules.default`; it closes over this flake's own
# inputs, so no special arguments are required from the consumer.
{ pi }:

{ config, lib, pkgs, ... }:

let
  lix = import ../lib/lix.nix { inherit lib; };

  inherit (lix.attrsets.construction) nameValuePair optionalAttrs;
  inherit (lix.attrsets.transformation) mapAttrs';
  inherit (lix.modules.construction) mkIf mkMerge;
  inherit (lix.packages.construction) hiPrio;

  cfg = config.programs.pi;
  system = pkgs.stdenv.hostPlatform.system;
in
{
  imports = [ ../modules ];

  config = mkIf cfg.enable {
    _module.args = {
      lix = import ../lib/lix.nix { inherit lib; };
      piInput = pi.packages.${system};
    };

    home.packages = [ cfg.package (hiPrio cfg.finalPackage) ];

    home.file = mkMerge [
      (optionalAttrs (cfg.settingsJson != null) {
        ".pi/agent/settings.json".text = cfg.settingsJson;
      })
      (optionalAttrs (cfg.modelsJson != null) {
        ".pi/agent/models.json".text = cfg.modelsJson;
      })
      (optionalAttrs (cfg.instructions != null) {
        ".pi/agent/AGENTS.md".text = cfg.instructions;
      })
      (mapAttrs' (name: source: nameValuePair ".pi/agent/extensions/${name}" {inherit source; force = true;}) cfg.extensions)
      (mapAttrs' (name: source: nameValuePair ".pi/agent/skills/${name}" {inherit source; force = true;}) cfg.skills)
    ];
  };
}