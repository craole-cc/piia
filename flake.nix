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

  outputs = {
    self,
    nixCore,
    ...
  } @ inputs: let
    nixpkgs = nixCore;
    paths = {
      modules = import ./modules {inherit inputs nixpkgs;};
      skills = ./skills;
      packages = ./packages;
      libraries = ./libraries;
    };

    libraries = import paths.libraries {
      inherit inputs paths nixpkgs;
    };
    inherit (libraries) mkArgs packagesFor;
    build = libraries.forAllSystems {};
  in
    {
      #~@ Code Quality
      checks = build (system: {
        default = self.packages.${system}.default;
        formatter = (packagesFor {inherit system;}).checks;
      });
      formatter = build (system: self.packages.${system}.formatter);

      #~@ Functionality
      lib = build (system: mkArgs {inherit system;});

      #~@ Packages
      overlays.default = final: prev: (packagesFor {pkgs = prev;}).pi.overlay final prev;
      packages = build (
        system: let
          packageSet = packagesFor {inherit system;};
          pi = packageSet.pi.package;
        in {
          inherit pi;
          inherit (packageSet) formatter;
          default = pi;
        }
      );
    }
    //
    #~@ Integration
    paths.modules.integration;
}
