{
  description = "Pi coding agent distribution: harness, skills, and mobile remote access";

  inputs = {
    nixCore.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nixHome = {
      repo = "home-manager";
      owner = "nix-community";
      type = "github";
      inputs.nixpkgs.follows = "nixCore";
    };
    nixDarwin = {
      ref = "master";
      repo = "nix-darwin";
      owner = "LnL7";
      type = "github";
      inputs.nixpkgs.follows = "nixCore";
    };
    pi = {
      ref = "stable";
      repo = "pi";
      owner = "earendil-works";
      type = "github";
      # inputs.nixpkgs.follows = "nixCore";
    };
  };

  outputs =
    {
      self,
      nixCore,
      ...
    }@inputs:
    let
      inherit (nixCore) lib;

      paths = {
        modules = ./modules;
        skills = ./skills;
        packages = ./packages;
        libraries = ./libraries;
      };

      libraries = import paths.libraries {
        inherit lib inputs paths;
        nixpkgs = nixCore;
      };
      inherit (libraries) mkArgs pkgsFor packagesFor;
      forAllSystems = libraries.forAllSystems { };
    in
    {
      lib = forAllSystems (system: mkArgs { inherit system; });

      packages = forAllSystems (
        system:
        let
          packageSet = packagesFor (pkgsFor system);
          pi = packageSet.pi.package;
        in
        {
          inherit pi;
          inherit (packageSet) formatter;
          default = pi;
        }
      );

      overlays.default = final: prev: (packagesFor prev).pi.overlay final prev;

      checks = forAllSystems (system: {
        default = self.packages.${system}.default;
      });

      formatter = forAllSystems (system: self.packages.${system}.formatter);

      homeManagerModules.default = import ./modules/home.nix { inherit mkArgs; };
    };
}
