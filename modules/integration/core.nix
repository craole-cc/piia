{
  lib,
  _module,
  imports,
  ...
}: {config, ...}: let
  cfg = config.programs.pi;
  inherit (lib.modules) mkIf;
  inherit (lib.meta) hiPrio;
in {
  inherit imports;
  config = {
    inherit _module;
    environment.systemPackages = mkIf cfg.enable [
      cfg.package
      (hiPrio cfg.finalPackage)
    ];
  };
}
