{
  description = "PiiA: Pi coding agent distribution with harness, skills, and mobile remote access";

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
    lix = {
      repo = "lix";
      owner = "craole-cc";
      type = "github";
    };

    # openai-codex = {
    #   repo = "codex";
    #   owner = "openai";
    #   type = "github";
    #   inputs.nixpkgs.follows = "nixPackages";
    # };
    openaiPlugins = {
      repo = "plugins";
      owner = "openai";
      type = "github";
      flake = false;
    };
    openaiSkills = {
      repo = "skills";
      owner = "openai";
      type = "github";
      flake = false;
    };
  };

  outputs = {self, ...} @ inputs: let
    resolved = {
      inputs =
        inputs
        // {
          inherit (inputs) pi;
          nixpkgs = inputs.nixCore;
        };
      paths = let
        modules = ./modules;
        skills = ./skills;
        packages = ./packages;
        libraries = ./libraries;
      in {
        modules = import modules resolved;
        src = self;
        inherit skills packages libraries;
      };
      inherit (resolved.inputs.nixpkgs) lib;
    };

    libraries = import resolved.paths.libraries resolved;
    inherit (libraries) forAllSystems mapAttrs' mkArgs nameValuePair packagesFor;
    build = forAllSystems {};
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
        in
          {
            inherit pi;
            inherit (packageSet) formatter;
            default = pi;
          }
          // mapAttrs' (name: plugin: nameValuePair "pi-${name}" plugin) packageSet.plugins
      );
    }
    //
    #~@ Integration
    resolved.paths.modules.integration;
}
