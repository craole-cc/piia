{
  extraModules ? [],
  extraSpecialArgs ? {},
  lix,
  modules,
  input,
  pkgs,
  system ? pkgs.stdenv.hostPlatform.system,
}: let
  inherit (lix.modules.evaluation) evalModules;

  #> `input` is the flake input itself; its per-system packages live under `pi.packages`.
  pi = {
    inherit input;
    packages = input.packages.${system};
  };

  eval = evalModules {
    #> `modules` is the root module (`./modules`); `extraModules` is a plain list.
    modules = [modules] ++ extraModules;
    specialArgs =
      {inherit pkgs lix pi system;}
      // extraSpecialArgs;
  };

  cfg = eval.config.programs.pi;
  opt = eval.options.programs.pi;
in
  #> `finalPackage` is already a derivation, so no `callPackage` is needed.
  cfg.finalPackage.overrideAttrs (old: {
    passthru =
      (old.passthru or {})
      // {
        inherit cfg opt;
        piConfig = cfg;
        piOptions = opt;
      };
  })
