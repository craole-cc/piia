{
  lix,
  paths,
  pkgs,
  inputs ? {nixpkgs = pkgs;},
  src ? paths.src or null,
  ...
}: let
  inherit (lix.sources.resolution) cleanSource;
  inherit (lix.sources.packages) pkgsFrom;

  # Resolve multiple packages from nixpkgs using pkgsFrom
  # Returns binaries: {treefmt = "/nix/store/.../bin/treefmt", ...}
  formatterPkgs = pkgsFrom {
    inputs = inputs;
    sources = {
      alejandra = "nixpkgs";
      rumdl = "nixpkgs";
      treefmt = "nixpkgs";
    };
    pkgs = pkgs;
    required = true;
  };

  alejandraBin = formatterPkgs.binaries.alejandra;
  rumdlBin = formatterPkgs.binaries.rumdl;
  treefmtBin = formatterPkgs.binaries.treefmt;

  config = pkgs.writeText "pi-treefmt.toml" ''
    [formatter.alejandra]
    command = "${alejandraBin}"
    includes = ["*.nix"]

    [formatter.rumdl]
    command = "${rumdlBin}"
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
    exec ${treefmtBin} --tree-root-file flake.nix --config-file ${config} "$@"
  '';
  checks = pkgs.runCommand "pi-format-check" {} ''
    cp -R ${source} source
    chmod -R u+w source
    ${treefmtBin} --tree-root "$PWD/source" --config-file ${config} --ci
    touch "$out"
  '';
}
