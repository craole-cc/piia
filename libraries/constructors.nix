{
  lib,
  inputs,
  paths,
  nixpkgs,
  ...
}: let
  inherit (lib.attrsets) attrNames genAttrs mapAttrs recursiveUpdate;
  inherit (lib.strings) isAttrs isString readFile;
  inherit (lib.trivial) seq;

  forAllSystems = {
    systems ? [
      "aarch64-darwin"
      "aarch64-linux"
      "x86_64-linux"
    ],
  }:
    genAttrs systems;

  pkgsFor = system: nixpkgs.legacyPackages.${system};

  packagesFor = {
    system ? null,
    pkgs ? null,
  } @ args:
    import paths.packages (mkArgs args);

  skillsFor = catalogue: {
    names = attrNames catalogue;
    contents = mapAttrs (_name: directory: readFile "${directory}/SKILL.md") catalogue;
  };

  resolvePkgsOrSystem = {
    system ? null,
    pkgs ? null,
  }:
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

  mkLix = argument:
    import paths.libraries {
      inherit inputs paths nixpkgs;
      lib =
        if isString argument
        then (resolvePkgsOrSystem {system = argument;}).pkgs.lib
        else if isAttrs argument && argument ? lib
        then argument.lib
        else if isAttrs argument && (argument ? system || argument ? pkgs)
        then
          (resolvePkgsOrSystem {
            system = argument.system or null;
            pkgs = argument.pkgs or null;
          }).pkgs.lib
        else argument;
    };

  mkArgs = {
    system ? null,
    pkgs ? null,
    extraArgs ? {},
    ...
  } @ args: let
    resolved =
      (resolvePkgsOrSystem {inherit system pkgs;})
      // {
        args = recursiveUpdate args extraArgs;
      };
  in
    seq resolved.pkgs (
      recursiveUpdate {
        inherit paths inputs;
        inherit (resolved) pkgs system;
        lix = mkLix {inherit (resolved) pkgs system;};
        skills = skillsFor (packagesFor {inherit (resolved) pkgs;}).pi.config.skills;
      }
      resolved.args
    );
in {
  inherit
    forAllSystems
    mkArgs
    mkLix
    packagesFor
    pkgsFor
    resolvePkgsOrSystem
    skillsFor
    ;
}
