{
  extraModules ? [],
  extraArgs ? {},
  lix,
  paths,
  inputs,
  input ? (
    if (inputs ? pi) && inputs.pi != null
    then inputs.pi
    else throw "packages.pi: inputs.pi must be an actual input"
  ),
  pkgs,
  system ? pkgs.stdenv.hostPlatform.system,
  ...
}: let
  inherit (lix.modules.evaluation) evalModules;
  inherit (lix.attrsets.aggregation) recursiveUpdate;

  #> `input` is the flake input itself; its per-system packages live under `pi.packages`.
  pi = {
    inherit input;
    overlay = input.overlays.default;
    packages = input.packages.${system};
  };

  specialArgs =
    recursiveUpdate {
      inherit
        pkgs
        lix
        pi
        system
        ;
    }
    extraArgs;

  evaluated = let
    eval = evalModules {
      modules = [paths.modules.default] ++ extraModules;
      inherit specialArgs;
    };
    config = eval.config.programs.pi;
    options = eval.options.programs.pi;
  in {
    inherit config options;
    args = recursiveUpdate pi {inherit config options;};
  };

  package = evaluated.config.finalPackage.overrideAttrs (old: {
    passthru = (old.passthru or {}) // evaluated.args;
  });
in {pi = evaluated.args // {inherit package;};}
