{mkArgs}: {
  config,
  pkgs,
  ...
}: let
  args = mkArgs {inherit pkgs;};
  inherit (args) lix paths;
  packages = import paths.packages args;
  inherit (lix.modules.construction) mkIf;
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

    environment.systemPackages = mkIf cfg.enable [
      cfg.package
      (hiPrio cfg.finalPackage)
    ];
  };
}
