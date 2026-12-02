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
    inherit (nixCore) lib;

    forAllSystems = lib.genAttrs [
      "aarch64-darwin"
      "aarch64-linux"
      "x86_64-linux"
    ];

    paths = {
      modules = ./modules;
      skills = ./skills;
      packages = ./packages;
      libraries = ./libraries;
    };

    pkgsFor = system: nixCore.legacyPackages.${system};
    packagesFor = pkgs: import paths.packages (mkArgs {inherit pkgs;});
    inherit (import paths.libraries {inherit lib inputs paths pkgsFor;}) mkArgs;
  in {
    lib = forAllSystems (system: mkArgs {inherit system;});

    packages = forAllSystems (system: let
      pi = (packagesFor (pkgsFor system)).pi.package;
    in {
      inherit pi;
      default = pi;
    });

    overlays.default = final: prev:
      (packagesFor prev).pi.overlay final prev;

    checks = forAllSystems (system: {
      default = self.packages.${system}.default;
    });

    formatter =
      forAllSystems (system: (pkgsFor system).nixfmt-tree);

    # homeManagerModules.default = import ./integrations/home-manager.nix {inherit (inputs) pi;};
  };
}
