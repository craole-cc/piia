{
  lib,
  inputs,
  paths,
  ...
}: let
  inherit (lib.strings) makeBinPath;
  inherit (lib.meta) hiPrio;
  inherit (lib.flakes.construction) mkArgs;

  pkgsFor = system: inputs.nixpkgs.legacyPackages.${system};

  packagesFor = {
    system ? null,
    pkgs ? null,
    ...
  } @ args:
    import paths.packages (mkArgs args);

  resolvePkgsOrSystem = {
    system ? null,
    pkgs ? null,
  }:
  #> Fail loudly if neither `system` nor `pkgs` was supplied.
    if system == null && pkgs == null
    then throw "mkArgs: at least one of `system` or `pkgs` must be non-null"
    else let
      pkgs' =
        if pkgs != null
        then pkgs
        else pkgsFor system;
      system' =
        if system != null
        then system
        else pkgs'.stdenv.hostPlatform.system;
    in {
      pkgs = pkgs';
      system = system';
    };

  #> Resolve the upstream Pi flake input from `inputs`. Prefers `piia`
  #> over `pi` so consumers can name the input either way, or keep both
  #> side by side. Returns `null` when neither is present, so callers can
  #> fall back to `pkgs.pi` (overlay) or throw their own message.
  #>
  #> The returned attrset matches the shape `packages/pi.nix` and
  #> `modules/default.nix` expect: `{ input, overlay, packages }`.
  resolvePiInput = {
    inputs ? inputs,
    prefer ? ["piia" "pi"],
  }: let
    candidate =
      builtins.foldl'
      (found: name:
        if found != null
        then found
        else let
          input = inputs.${name} or null;
        in
          if input != null && input ? packages
          then input
          else null)
      null
      prefer;
  in
    if candidate == null
    then null
    else {
      input = candidate;
      overlay =
        candidate.overlays.default or (throw ''
          resolvePiInput: the resolved Pi input does not expose `overlays.default`.
          This usually means the input is not `github:earendil-works/pi`.
        '');
      inherit (candidate) packages;
    };

  packages = {
    inherit packagesFor pkgsFor resolvePiInput resolvePkgsOrSystem;
    construction = {inherit hiPrio makeBinPath packagesFor pkgsFor;};
    resolution = {
      inherit resolvePiInput resolvePkgsOrSystem;
      ofPiInput = resolvePiInput;
      ofPkgsOrSystem = resolvePkgsOrSystem;
    };
  };
in {
  inherit
    packagesFor
    pkgsFor
    resolvePiInput
    resolvePkgsOrSystem
    packages
    ;
}
