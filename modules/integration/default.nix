args: let
  paths =
    {
      modules = ../default.nix;
      libraries = ../../libraries;
    }
    // (args.paths or {});
  moduleArgs = args // {inherit paths;};

  core = import ./core.nix moduleArgs;
  home = import ./home.nix moduleArgs;
  withDefault = module: {
    pi = module;
    default = module;
  };
in {
  integration = {
    nixosModules = withDefault core;
    darwinModules = withDefault core;
    homeModules = withDefault home;
  };
}
