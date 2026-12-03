{lib, ...}: let
  inherit (lib.attrsets) attrNames mapAttrs;
  inherit (lib.filesystem.access) readFile;

  skillsFor = catalogue: {
    names = attrNames catalogue;
    contents = mapAttrs (_name: directory: readFile "${directory}/SKILL.md") catalogue;
  };
in {
  inherit skillsFor;
  collections = {
    inherit skillsFor;
    skills = {for = skillsFor;};
  };
}
