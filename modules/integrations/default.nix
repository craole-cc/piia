args: let
  core = import ./core.nix args;
  home = import ./home.nix args;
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
