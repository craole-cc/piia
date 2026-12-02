{
  inputs,
  paths,
} @ args: let
  nixpkgs = inputs.nixpkgs;
  moduleArgs = args // {inherit nixpkgs;};
  core = import ./core.nix moduleArgs;
  home = import ./home.nix moduleArgs;
  withDefault = module: {
    pi = module;
    default = module;
  };
in {
  nixosModules = withDefault core;
  darwinModules = withDefault core;
  homeModules = withDefault home;
}
