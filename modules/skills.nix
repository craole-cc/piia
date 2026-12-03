{
  lix,
  paths,
  pkgs,
  ...
}: let
  inherit (lix.attrsets.access) attrNames;
  inherit (lix.attrsets.construction) listToAttrs nameValuePair;
  inherit (lix.filesystem.access) readDir;
  inherit (lix.filesystem.predicates) pathExists;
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

  #? `paths.skills` is only present when this module is evaluated through
  #? `lib.mkArgs` or `packages/pi.nix`. Direct consumer imports skip local
  #? skills; curated skills still load.
  skillsDir = paths.skills or null;
  hasLocal = skillsDir != null && pathExists skillsDir;
  entries =
    if hasLocal
    then readDir skillsDir
    else {};
  localFiles =
    if hasLocal
    then
      filter
      (file: (entries.${file} == "regular") && (hasSuffix ".md" file))
      (attrNames entries)
    else [];
  stemOf = file: substring 0 (stringLength file - 3) file;
  local = listToAttrs (
    map (
      file:
        nameValuePair (stemOf file) (
          pkgs.runCommandLocal "skill-${stemOf file}" {} ''
            mkdir -p "$out"
            cp ${skillsDir + "/${file}"} "$out/SKILL.md"
          ''
        )
    )
    localFiles
  );
in {
  config.programs.pi.skills = curated // local;
}
