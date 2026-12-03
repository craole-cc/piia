{lib, ...}:
# Namespaced lib subset for this flake, mirroring the dotDots conventions.
# Build it once per evaluation from a plain lib and pass it as `lix`.
let
  inherit
    (lib)
    attrsets
    filesystem
    generators
    lists
    modules
    options
    sources
    strings
    trivial
    types
    ;
  inherit (attrsets) recursiveUpdate;
in
  recursiveUpdate lib {
    attrsets = recursiveUpdate attrsets {
      access = {
        inherit (attrsets) attrNames attrValues;
      };
      aggregation = {
        inherit (attrsets) recursiveUpdate;
      };
      construction = {
        inherit (attrsets) nameValuePair optionalAttrs listToAttrs genAttrs;
      };
      predicates = {
        inherit (attrsets) isDerivation;
      };
      transformation = {
        inherit (attrsets) concatMapAttrs mapAttrs' mapAttrsToList;
      };
    };

    generators = recursiveUpdate generators {
      construction = {
        inherit (generators) toJSON;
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

    strings = recursiveUpdate strings {
      construction = {
        inherit (strings) optionalString toJSON;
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
        inherit (strings) hasPrefix hasSuffix isString;
      };
    };

    sources = recursiveUpdate sources {
      resolution = {inherit (sources) cleanSource;};
    };

    filesystem = recursiveUpdate filesystem {
      access = {
        inherit (filesystem) readDir;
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
