args: let
  inputs =
    if args ? inputs.nixpkgs
    then args.inputs
    else throw "inputs.nixpkgs is required in moduleArgs";

  lib =
    args.lib or (inputs.nixpkgs.lib or (
      throw "lib is required in moduleArgs"
    ));

  paths =
    (args.paths or {})
    // {
      modules = args.paths.modules or ./.;
      libraries = args.paths.libraries or ../libraries;
      skills = args.paths.skills or ../skills;
    };

  _module.args = removeAttrs (args
    // {
      inherit inputs paths;
      lix = import paths.libraries {inherit inputs paths;};
      pi = let
        input = inputs.pi;
      in {
        inherit input;
        overlay = input.overlays.default;
        inherit (input) packages;
      };
    }) ["lib"];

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
