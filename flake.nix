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
      "x86_64-darwin"
      "x86_64-linux"
    ];

    paths = {
      modules = ./modules; #? Root module. `modules/default.nix` owns its own imports.
      skills = ./skills; #? Local skill markdown files, one `<name>.md` each.
      packages = ./packages; #? Pi package derivations, one `<name>.nix` each.
    };

    lixFor = pkgs: import ./lib {inherit (pkgs) lib;};
    pkgsFor = system: nixCore.legacyPackages.${system};

    mkArgs = {
      system ? null,
      pkgs ? null,
      ...
      #> Bind remaining caller arguments so custom passthrough fields are preserved.
    } @ extraArgs: let
      resolved =
        #> Fail loudly if neither `system` nor `pkgs` was supplied.
        if system == null && pkgs == null
        then throw "mkArgs: at least one of `system` or `pkgs` must be non-null"
        else let
          pkgs' =
            if pkgs != null
            then pkgs
            else pkgsFor system;
          system' =
            if system != null
            then system
            else pkgs'.stdenv.hostPlatform.system;
        in {
          pkgs = pkgs';
          system = system';
        };

      lix = lixFor resolved.pkgs;
    in
      lib.seq resolved.pkgs (
        lib.recursiveUpdate {
          inherit lix paths inputs;
          inherit (resolved) pkgs system;
        }
        extraArgs
      );

    #> `packages/pi.nix` takes the flake inputs to resolve it's input itself and indexes `.packages.${system}` internally.
    mkPi = pkgs: import paths.packages.pi (mkArgs pkgs);
  in {
    lib = {inherit mkArgs mkPi paths;};

    packages = forAllSystems (system: let
      pi = (mkPi (pkgsFor system)).package;
    in {
      inherit pi;
      default = pi;
    });

    # overlays.default = final: _prev: {
    #   pi = mkPi final;
    # };

    checks = forAllSystems (system: {
      default = self.packages.${system}.default;
    });

    formatter = forAllSystems (system: (pkgsFor system).nixfmt-tree);

    # homeManagerModules.default = import ./integrations/home-manager.nix {inherit (inputs) pi;};
  };
}
