{
  pkgs,
  lix,
  piInput,
  modules ? [],
  coreModules ? import ../modules,
  extraModules ? [],
  extraSpecialArgs ? {},
}: let
  inherit (lix.lists.) lib;
in
pkgs.lib.evalModules {
  modules =
    [coreModules] ++ toList extraModules
    ++ (
      if pkgs.lib.isList modules
      then modules
      else [modules]
    );
  specialArgs =
    {
      inherit
        pkgs
        lix
        piInput
        ;
    }
    // extraSpecialArgs;
}
