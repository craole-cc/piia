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

  lix = import paths.libraries {inherit inputs lib paths;};

  #? Prefer `inputs.piia`, then `inputs.pi`. `null` means the consumer
  #? is expected to enable the overlay (`pkgs.pi`) or set
  #? `programs.pi.package` explicitly.
  pi =
    if args ? pi && args.pi != null
    then args.pi
    else lix.packages.resolution.pi {inherit inputs;};

  _module.args = removeAttrs (
    args
    // {inherit inputs paths lix;}
    // lix.optionalAttrs (pi != null) {inherit pi;}
  ) ["lib"];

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
