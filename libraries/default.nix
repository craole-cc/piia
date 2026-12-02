{
  lib,
  inputs ? null,
  paths ? null,
  pkgsFor ? null,
}: let
  inherit (lib.attrsets) optionalAttrs recursiveUpdate;
  base =
    recursiveUpdate
    (import ./base.nix {inherit lib;})
    (
      optionalAttrs
      (inputs != null && paths != null && pkgsFor != null)
      (import ./constructors.nix {inherit lib inputs paths pkgsFor;})
    );
in
  base
