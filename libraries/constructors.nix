{
  lib,
  inputs,
  paths,
  pkgsFor,
}: let
  inherit (lib.attrsets) recursiveUpdate;
  inherit (lib.trivial) seq;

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

  mkLix = {
    system ? null,
    pkgs ? null,
  }: let
    resolved = resolvePkgsOrSystem {inherit system pkgs;};
  in
    import paths.libraries {inherit (resolved.pkgs) lib;};

  mkArgs = {
    system ? null,
    pkgs ? null,
    extraArgs ? {},
    ...
  } @ args: let
    resolved =
      (resolvePkgsOrSystem {inherit system pkgs;})
      // {args = recursiveUpdate args extraArgs;};
  in
    seq resolved.pkgs (
      recursiveUpdate {
        inherit paths inputs;
        inherit (resolved) pkgs system;
        lix = mkLix resolved.pkgs;
      }
      resolved.args
    );
in {inherit mkArgs mkLix;}
