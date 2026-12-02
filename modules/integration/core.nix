{
  lib ? inputs.nixpkgs.lib or (throw "lib is required in moduleArgs"),
  inputs,
  paths,
}: {config, ...}: let
  cfg = config.programs.pi;
  inherit (lib.modules) mkIf;
  inherit (lib.meta) hiPrio;
in {
  imports = [(import paths.modules {inherit inputs;}).default];
  config = {
    _module.args = {
      inherit inputs paths;
      lix = import paths.libraries {inherit inputs paths;};
      pi = let
        input = inputs.pi;
      in {
        inherit input;
        overlay = input.overlays.default;
        inherit (input) packages;
      };
    };
    environment.systemPackages = mkIf cfg.enable [
      cfg.package
      (hiPrio cfg.finalPackage)
    ];
  };
}
