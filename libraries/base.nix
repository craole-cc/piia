{lib, ...}:
# Namespaced lib subset for this flake, mirroring the dotDots conventions.
# Build it once per evaluation from a plain lib and pass it as `lix`.
let
  inherit
    (lib)
    attrsets
    modules
    lists
    options
    strings
    filesystem
    types
    trivial
    ;
  packages = lib.packages or {};
  inherit (attrsets) recursiveUpdate;
in
  recursiveUpdate lib {
    attrsets = recursiveUpdate attrsets {
      construction = {
        inherit
          (attrsets)
          nameValuePair
          optionalAttrs
          listToAttrs
          genAttrs
          ;
      };
      aggregation = {
        inherit (attrsets) recursiveUpdate;
      };
      transformation = {
        inherit (attrsets) concatMapAttrs mapAttrs' mapAttrsToList;
      };
      access = {
        inherit (attrsets) attrNames attrValues;
      };
    };

    lists = recursiveUpdate lists {
      construction = {
        inherit (lists) optional toList;
      };
      transformation = {
        inherit (lib) filter;
      };
      predicates = {
        inherit (lists) elem isList;
      };
    };

    modules = recursiveUpdate modules {
      evaluation = {
        inherit (modules) evalModules;
      };
      construction = {
        inherit (modules) mkIf mkMerge mkForce;
      };
    };

    options = recursiveUpdate options {
      construction = {
        inherit (options) mkOption mkEnableOption;
      };
    };

    packages = recursiveUpdate packages {
      construction = {
        inherit (lib) hiPrio;
      };
      access = {
        inherit (lib) makeBinPath;
      };
    };

    strings = recursiveUpdate strings {
      construction = {
        inherit (trivial) optionalString;
        inherit (strings) toJSON;
      };
      transformation = {
        inherit (strings) escapeShellArg escapeShellArgs replaceStrings;
      };
      aggregation = {
        inherit (strings) concatStringsSep;
      };
      access = {
        inherit (strings) stringLength substring;
      };
      predicates = {
        inherit (strings) hasPrefix hasSuffix;
      };
    };

    filesystem = recursiveUpdate filesystem {
      access = {
        inherit (filesystem) readDir readFile;
      };
      predicates = {
        inherit (filesystem) pathExists;
      };
    };

    types = recursiveUpdate types {
      primitives = {
        inherit
          (types)
          package
          path
          str
          bool
          ;
      };
      combinators = {
        inherit
          (types)
          attrsOf
          listOf
          nullOr
          enum
          oneOf
          ;
      };
    };

    trivial = recursiveUpdate trivial {
      evaluation = {inherit (trivial) seq deepSeq;};
    };
  }
