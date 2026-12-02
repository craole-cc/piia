{
  lib,
  inputs ? null,
  paths ? null,
  nixpkgs ? null,
}: let
  inherit (lib.attrsets) optionalAttrs recursiveUpdate;
  base = recursiveUpdate (import ./base.nix {inherit lib;}) (
    optionalAttrs (inputs != null && paths != null && nixpkgs != null) (
      import ./constructors.nix {
        inherit
          lib
          inputs
          paths
          nixpkgs
          ;
      }
    )
  );
in
  base
