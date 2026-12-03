{lib, ...}: let
  inherit (lib.strings) concatStringsSep readFile;
  inherit (lib.lists) toList;
  inherit (lib.trivial) pathExists;
in {
  filesystem = {
    access = {
      inherit readFile;
    };
    construction = {
      mkPath = root: stem:
        concatStringsSep "/" (toList root ++ toList stem);
    };
    predicates = {
      inherit pathExists;
    };
  };
}
