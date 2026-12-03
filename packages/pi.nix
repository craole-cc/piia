{
  extraModules ? [],
  extraArgs ? {},
  lix,
  paths,
  inputs,
  input ? lix.packages.resolution.pi {inherit inputs;},
  pkgs,
  system ? pkgs.stdenv.hostPlatform.system,
  ...
}: let
  inherit (lix.modules.evaluation) evalModules;
  inherit (lix.attrsets.aggregation) recursiveUpdate;

  #> `input` is `{ input, overlay, packages }` or `null`.
  pi =
    if input == null
    then null
    else input;

  specialArgs =
    recursiveUpdate {inherit pkgs lix paths system;} (
      if pi != null
      then {inherit pi;}
      else {}
    )
    // extraArgs;

  evaluated = let
    eval = evalModules {
      modules = [paths.modules.default] ++ extraModules;
      inherit specialArgs;
    };
    config = eval.config.programs.pi;
    options = eval.options.programs.pi;
  in {
    inherit config options;
    args =
      (
        if pi != null
        then pi
        else {}
      )
      // {inherit config options;};
  };

  package = evaluated.config.finalPackage.overrideAttrs (old: {
    passthru = (old.passthru or {}) // evaluated.args;
  });
in
  if pi == null
  then
    throw ''
      packages.pi: no Pi flake input found under `inputs.piia` or `inputs.pi`.
      Add one of them to your flake inputs, or set `programs.pi.package` explicitly.
    ''
  else {pi = evaluated.args // {inherit package;};}
