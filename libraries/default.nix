{
  inputs,
  paths,
  lib ? inputs.nixpkgs.lib or (throw "lib is required in from nixpkgs"),
  lix ? inputs.lix.lib or (throw "lix is required from lix input"),
  ...
} @ passthru: let
  inherit (lib.attrsets) recursiveUpdate;
  inherit (lib.lists) foldl';

  mergeLibraries = extensions:
    foldl'
    (acc: extension:
      recursiveUpdate
      acc
      (extension (recursiveUpdate passthru {
        inherit inputs paths;
        lib = acc;
      })))
    lix
    extensions;
in
  mergeLibraries [
    (import ./base.nix)
    (import ./filesystem.nix)
    (import ./components.nix)
    (import ./constructors.nix)
    (import ./packages.nix)
  ]
