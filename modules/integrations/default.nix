{mkArgs}: let
  core = import ./core.nix {inherit mkArgs;};
  home = import ./home.nix {inherit mkArgs;};
  withDefault = module: {
    pi = module;
    default = module;
  };
in {
  nixosModules = withDefault core;
  darwinModules = withDefault core;
  homeModules = withDefault home;
}
