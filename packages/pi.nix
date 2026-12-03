{
  extraModules ? [],
  extraArgs ? {},
  lix,
  paths,
  inputs,
  input ? null,
  pkgs,
  system ? pkgs.stdenv.hostPlatform.system,
  ...
}: let
  inherit (lix.attrsets.aggregation) recursiveUpdate;
  inherit (lix.attrsets.construction) optionalAttrs;
  inherit (lix.modules.evaluation) evalModules;
  inherit (lix.packages.resolution) ofPiInput;

  #> Resolve once, so the rest of the file deals with `pi` (or `null`).
  pin =
    if input != null
    then input
    else ofPiInput {inherit inputs;};

  args =
    recursiveUpdate
    {inherit pkgs lix paths system;}
    (optionalAttrs (pin != null) {pi = {input = pin;};})
    // extraArgs;

  evaluated = let
    eval = evalModules {
      modules = [paths.modules.default] ++ extraModules;
      specialArgs = args;
    };
    config = eval.config.programs.pi;
    options = eval.options.programs.pi;
  in {
    inherit config options;
    args = args.pi // {inherit config options;};
  };

  package = evaluated.config.finalPackage.overrideAttrs (old: {
    passthru = (old.passthru or {}) // evaluated.args;
  });
in
  if pin != null
  then {pi = evaluated.args // {inherit package;};}
  else
    throw ''
      packages.pi: no Pi flake input found under `inputs.piia` or `inputs.pi`.
      Add one of them to your flake inputs, or set `programs.pi.package` explicitly.
    ''
