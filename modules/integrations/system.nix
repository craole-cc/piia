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

  _module.args = {
    inherit lix;
    inherit (packages) pi;
  };

  config = mkIf cfg.enable {
    environment.systemPackages = [cfg.package (hiPrio cfg.finalPackage)];
  };
}
