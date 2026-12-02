{lib, inputs, paths, pkgsFor}: let
  lixFor = pkgs: import paths.libraries {inherit (pkgs) lib;};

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

  mkPi = pkgs: (import paths.packages (mkArgs {inherit pkgs;})).pi;
in {inherit mkArgs mkPi;}
