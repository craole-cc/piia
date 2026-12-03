{lib, ...}: let
  inherit (lib.attrsets) attrNames mapAttrs;
  inherit (lib.filesystem.access) readFile;
in {
  skills.catalogue.skillsFor = catalogue: {
    names = attrNames catalogue;
    contents = mapAttrs (_name: directory: readFile "${directory}/SKILL.md") catalogue;
  };
}
