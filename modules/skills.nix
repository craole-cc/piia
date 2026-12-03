{
  lix,
  paths,
  inputs,
  pkgs,
  ...
}: let
  inherit (lix.attrsets.access) attrNames;
  inherit (lix.attrsets.construction) listToAttrs nameValuePair;
  inherit (lix.filesystem.access) readDir;
  inherit (lix.filesystem.construction) mkPath;
  inherit (lix.filesystem.predicates) pathExists;
  inherit (lix.lists.transformation) filter;
  inherit (lix.strings.access) stringLength substring;
  inherit (lix.strings.predicates) hasSuffix;

  openai = let
    source =
      inputs.openaiSkills or (inputs.openai-skills or (
        throw "openaiSkills input missing"
      ));
  in
    listToAttrs (map (
      name:
        nameValuePair name
        (mkPath source ["skills" ".curated" name])
    ) ["gh-fix-ci" "gh-address-comments"]);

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
in {config = {programs.pi.skills = openai // local;};}
