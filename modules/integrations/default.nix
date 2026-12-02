{
  inputs,
  nixpkgs,
}: let
  core = import ./core.nix {inherit inputs nixpkgs;};
  home = import ./home.nix {inherit inputs nixpkgs;};
  withDefault = module: {
    pi = module;
    default = module;
  };
in {
  nixosModules = withDefault core;
  darwinModules = withDefault core;
  homeModules = withDefault home;
}
