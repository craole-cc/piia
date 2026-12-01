{
  description = "Pi coding agent distribution: harness, skills, and mobile remote access";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      repo = "home-manager";
      owner = "nix-community";
      type = "github";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    pi = {
      ref = "stable";
      repo = "pi";
      owner = "earendil-works";
      type = "github";
      # inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    self,
    nixpkgs,
    home-manager,
    pi,
    ...
  }: let
    systems = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    forAllSystems = nixpkgs.lib.genAttrs systems;

    lixFor = pkgs: import ./lib {lib = pkgs.lib;};
  in {
    packages = forAllSystems (
      system: let
        pkgs = nixpkgs.legacyPackages.${system};
        lix = lixFor pkgs;
      in {
        default = pkgs.callPackage ./lib/make-pi.nix {
          inherit lix;
          piInput = pi.packages.${system};
        };
        pi = pkgs.callPackage ./lib/make-pi.nix {
          inherit lix;
          piInput = pi.packages.${system};
        };
      }
    );

    overlays.default = final: _previous: {
      craole-pi = final.callPackage ./lib/make-pi.nix {
        lix = lixFor final;
        piInput = pi.packages.${final.stdenv.hostPlatform.system};
      };
    };

    homeManagerModules.default = import ./integrations/home-manager.nix {inherit pi;};

    checks = forAllSystems (system: {
      default = self.packages.${system}.default;
    });

    formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);
  };
}
