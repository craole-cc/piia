{
  pkgs,
  lix,
  piInput,
  modules ? [ ],
  extraSpecialArgs ? { },
}:

let
  coreModule = import ../modules; 
in
  pkgs.lib.evalModules {
    modules = [ coreModule ] ++ (if pkgs.lib.isList modules then modules else [ modules ]);
    specialArgs = {
      inherit
        pkgs
        lix
        piInput
        ;
    }
    // extraSpecialArgs;
  }
