{ lib }:
# Namespaced lib subset for this flake, mirroring the dotDots conventions.
# Build it once per evaluation from a plain lib and pass it as `lix`.
let
  inherit (lib)
    attrNames
    concatMapAttrs
    concatStringsSep
    elem
    genAttrs
    hasPrefix
    hasSuffix
    hiPrio
    isList
    listToAttrs
    makeBinPath
    mapAttrs'
    mkEnableOption
    mkForce
    mkIf
    mkMerge
    mkOption
    nameValuePair
    optional toList
    optionalAttrs
    optionalString
    pathExists
    readDir
    readFile
    recursiveUpdate
    replaceStrings
    stringLength
    substring
    toJSON
    escapeShellArg
    escapeShellArgs
    ;
in
{
  attrsets = {
    construction = {
      inherit nameValuePair optionalAttrs listToAttrs genAttrs;
    };
    aggregation = {
      inherit recursiveUpdate;
    };
    transformation = {
      inherit mapAttrs' concatMapAttrs;
    };
    access = {
      inherit attrNames;
    };
  };

  lists = {
    construction = {
      inherit optional toList;
    };
    transformation = {
      inherit (lib) filter;
    };
    predicates = {
      inherit elem isList;
    };
  };

  modules = {
    construction = {
      inherit mkIf mkMerge mkForce;
    };
  };

  options = {
    construction = {
      inherit mkOption mkEnableOption;
    };
  };

  packages = {
    construction = {
      inherit hiPrio;
    };
    access = {
      inherit makeBinPath;
    };
  };

  strings = {
    construction = {
      inherit toJSON;
    };
    transformation = {
      inherit escapeShellArg escapeShellArgs replaceStrings;
    };
    aggregation = {
      inherit concatStringsSep;
    };
    access = {
      inherit stringLength substring;
    };
    predicates = {
      inherit hasPrefix hasSuffix;
    };
  };

  filesystem = {
    access = {
      inherit readDir readFile;
    };
    predicates = {
      inherit pathExists;
    };
  };

  types = {
    primitives = {
      package = lib.types.package;
      path = lib.types.path;
      str = lib.types.str;
      bool = lib.types.bool;
    };
    combinators = {
      inherit (lib.types) attrsOf listOf nullOr enum oneOf;
    };
  };

  trivial = {
    inherit optionalString;
  };
}
