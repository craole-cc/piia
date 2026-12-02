{
  lib ? (
    if nixpkgs != null && nixpkgs ? lib
    then nixpkgs.lib
    else throw "libraries: provide lib or nixpkgs with a lib attribute"
  ),
  inputs ? null,
  paths ? null,
  nixpkgs ? null,
  ...
} @ passthru: let
  inherit (lib.attrsets) optionalAttrs recursiveUpdate;
  args = passthru // {inherit lib inputs paths nixpkgs;};
  base = recursiveUpdate (import ./base.nix args) (
    optionalAttrs
    (inputs != null && paths != null && nixpkgs != null)
    (import ./constructors.nix args)
  );
in
  base
