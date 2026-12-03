{lib, ...}: let
  inherit (lib.strings) concatStringsSep readFile makeBinPath;
  inherit (lib.lists) toList;
  inherit (lib.trivial) pathExists;

  mkPath = root: stem:
    concatStringsSep "/" (toList root ++ toList stem);
in {
  inherit mkPath;
  filesystem = {
    inherit mkPath;
    access = {
      inherit readFile;
    };
    construction = {
      inherit makeBinPath mkPath;
    };
    predicates = {
      inherit pathExists;
    };
  };
}
