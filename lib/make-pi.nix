{
  pkgs,
  lix,
  piInput,
  modules ? [ ],
  extraSpecialArgs ? { },
}:

let
  evalPi = import ./eval-pi.nix;
  evaluated = evalPi {
    inherit
      pkgs
      lix
      piInput
      modules
      extraSpecialArgs
      ;
  };
  cfg = evaluated.config.programs.pi;
in
  cfg.finalPackage.overrideAttrs (old: {
    passthru = (old.passthru or { }) // {
      piConfig = evaluated.config.programs.pi;
      piOptions = evaluated.options.programs.pi;
    };
  })