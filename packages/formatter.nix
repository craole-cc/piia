{pkgs, ...}: let
  config = pkgs.writeText "pi-treefmt.toml" ''
    [formatter.alejandra]
    command = "${pkgs.alejandra}/bin/alejandra"
    includes = ["*.nix"]
  '';
in {formatter = pkgs.writeShellScriptBin "pi-format" ''
  exec ${pkgs.treefmt}/bin/treefmt --tree-root-file flake.nix --config-file ${config} "$@"
'';}
