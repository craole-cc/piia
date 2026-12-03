args: let
  inputs = args.inputs or {};

  lib =
    args.lib or (inputs.nixpkgs.lib or (
      throw "modules: `lib` or `inputs.nixpkgs.lib` is required in moduleArgs"
    ));

  paths =
    (args.paths or {})
    // {
      modules = args.paths.modules or ./.;
      libraries = args.paths.libraries or ../libraries;
      skills = args.paths.skills or ../skills;
    };

  #? `pi` is the upstream flake input. Consumers that import this module
  #? directly (without going through `lib.mkArgs`) may not pass it, in
  #? which case `programs.pi.package` must be set explicitly or the overlay
  #? must be enabled so `pkgs.pi` exists.
  pi =
    if args ? pi && args.pi != null
    then args.pi
    else let
      input = inputs.pi or null;
    in
      if input != null
      then {
        inherit input;
        overlay = input.overlays.default;
        inherit (input) packages;
      }
      else null;

  _module.args = removeAttrs (args
    // {
      inherit inputs paths;
      lix = import paths.libraries {inherit inputs paths;};
    }
    // (
      if pi != null
      then {inherit pi;}
      else {}
    )) ["lib"];

  imports = [(import paths.modules {inherit inputs;}).default];

  resolvedArgs = {inherit _module imports inputs lib paths;};

  modules = {
    integration = import ./integration resolvedArgs;
    default.imports = [
      ./core.nix
      ./skills.nix
    ];
  };
in
  modules.integration // {inherit (modules) default;}
