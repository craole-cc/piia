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
      packages = args.paths.packages or ../packages;
    };

  lix = import paths.libraries {inherit inputs lib paths;};
  inherit (lix.packages.resolution) ofPiInput;
  inherit (lix.attrsets.construction) optionalAttrs;

  #? Prefer `inputs.piia`, then `inputs.pi`. `null` means the consumer
  #? is expected to enable the overlay (`pkgs.pi`) or set
  #? `programs.pi.package` explicitly.
  pi =
    if args ? pi && args.pi != null
    then args.pi
    else ofPiInput {inherit inputs;};

  _module.args = removeAttrs (
    args
    // {inherit inputs paths lix;}
    // optionalAttrs (pi != null) {inherit pi;}
  ) ["lib"];

  imports = [(import paths.modules {inherit inputs;}).default];

  resolvedArgs = {inherit _module imports inputs lib paths;};

  modules = {
    integration = import ./integration resolvedArgs;
    default.imports = [
      ./base.nix
      ./skills.nix
    ];
  };
in
  modules.integration // {inherit (modules) default;}
