{
  inputs,
  nixpkgs,
  paths ? {
    modules = ../default.nix;
    libraries = ../../libraries;
  },
}:
# NixOS and nix-darwin module. See home.nix for why injected module arguments
# are closure values rather than values derived from `config` or `pkgs`.
let
  modules = import paths.modules {inherit inputs;};

  lix = import paths.libraries {
    inherit inputs paths nixpkgs;
  };
  input = inputs.pi;
  pi = {
    inherit input;
    overlay = input.overlays.default;
    inherit (input) packages;
  };
in
  {
    config,
    pkgs,
    ...
  }: let
    inherit (lix.modules.construction) mkIf;
    inherit (lix.packages.construction) hiPrio;

    cfg = config.programs.pi;
  in {
    imports = [modules.default];

    config = {
      _module.args = {
        inherit lix pi;
      };

      environment.systemPackages = mkIf cfg.enable [
        cfg.package
        (hiPrio cfg.finalPackage)
      ];
    };
  }
