{
  inputs,
  nixpkgs,
}:
# NixOS and nix-darwin module. See home.nix for why injected module arguments
# are closure values rather than values derived from `config` or `pkgs`.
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
