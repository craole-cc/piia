{
  lix,
  paths,
  pkgs,
  src ? paths.src or null,
  ...
}: let
  inherit (lix.sources.resolution) cleanSource;
  config = pkgs.writeText "pi-treefmt.toml" ''
    [formatter.alejandra]
    command = "${pkgs.alejandra}/bin/alejandra"
    includes = ["*.nix"]

    [formatter.rumdl]
    command = "${pkgs.rumdl}/bin/rumdl"
    options = ["fmt"]
    includes = ["*.md"]
  '';

  #? `src` defaults to the flake source tree. `paths.modules` lives at
  #? `<root>/modules`, so the parent is the repo root.
  source =
    if src != null
    then src
    else cleanSource (dirOf paths.modules);
in {
  formatter = pkgs.writeShellScriptBin "pi-format" ''
    exec ${pkgs.treefmt}/bin/treefmt --tree-root-file flake.nix --config-file ${config} "$@"
  '';
  checks = pkgs.runCommand "pi-format-check" {} ''
    cp -R ${source} source
    chmod -R u+w source
    ${pkgs.treefmt}/bin/treefmt --tree-root "$PWD/source" --config-file ${config} --ci
    touch "$out"
  '';
}
