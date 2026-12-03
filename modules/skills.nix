{
  lix,
  paths,
  pkgs,
  ...
}: let
  inherit (lix.attrsets.access) attrNames;
  inherit (lix.attrsets.construction) listToAttrs nameValuePair;
  inherit (lix.filesystem.access) readDir;
  inherit (lix.lists.transformation) filter;
  inherit (lix.strings.access) stringLength substring;
  inherit (lix.strings.predicates) hasSuffix;

  openaiSource = pkgs.fetchFromGitHub {
    owner = "openai";
    repo = "skills";
    rev = "49f948faa9258a0c61caceaf225e179651397431";
    hash = "sha256-t4oGnFg0YpxJaQiFpgTiwYhaFoZK6wPDiqvHoG0bXiU=";
  };
  curatedNames = [
    "gh-fix-ci"
    "gh-address-comments"
  ];
  curated = listToAttrs (
    map (name: nameValuePair name (openaiSource + "/skills/.curated/${name}")) curatedNames
  );

  entries = readDir paths.skills;
  localFiles = filter (file: entries.${file} == "regular" && hasSuffix ".md" file) (
    attrNames entries
  );
  stemOf = file: substring 0 (stringLength file - 3) file;
  local = listToAttrs (
    map (
      file:
        nameValuePair (stemOf file) (
          pkgs.runCommandLocal "skill-${stemOf file}" {} ''
            mkdir -p "$out"
            cp ${paths.skills + "/${file}"} "$out/SKILL.md"
          ''
        )
    )
    localFiles
  );
in {
  config.programs.pi.skills = curated // local;
}
