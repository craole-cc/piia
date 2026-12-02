{
  pkgs,
  inputs,
  ...
}: let
  config = pkgs.writeText "pi-treefmt.toml" ''
    [formatter.alejandra]
    command = "${pkgs.alejandra}/bin/alejandra"
    includes = ["*.nix"]
  '';
in {
  formatter = pkgs.writeShellScriptBin "pi-format" ''
    exec ${pkgs.treefmt}/bin/treefmt --tree-root-file flake.nix --config-file ${config} "$@"
  '';
  checks = pkgs.runCommand "pi-format-check" {} ''
    cp -R ${inputs.self} source
    chmod -R u+w source
    ${pkgs.treefmt}/bin/treefmt --tree-root "$PWD/source" --config-file ${config} --ci
    touch "$out"
  '';
}
