{
  lib,
  inputs,
  paths,
  ...
}: let
  inherit (lib.attrsets) attrValues isDerivation;
  inherit (lib.lists) concatLists foldl' unique;
  inherit (lib.strings) makeBinPath hasPrefix;
  inherit (lib.meta) hiPrio;
  inherit (lib.flakes) mkArgs;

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
      foldl'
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

  #> Resolve a Pi package spec to the string Pi reads from settings.json.
  #> A spec is a derivation (built by Nix) or a raw string.
  specSource = spec:
    if isDerivation spec
    then toString spec
    else spec;

  #> Local sources are paths that Pi reads in place. Everything else
  #> (`npm:`, `git:`, URLs) is fetched by Pi at runtime, outside the lockfile.
  isLocalSource = source:
    hasPrefix "/" source || hasPrefix "./" source || hasPrefix "../" source;

  isRuntimeSpec = spec: !(isLocalSource (specSource spec));

  packageSets = {
    base = pkgs: with pkgs; [ripgrep fd git];
    nix = pkgs: with pkgs; [alejandra treefmt deadnix statix nixfmt-rfc-style];
    node = pkgs: with pkgs; [nodejs_22 nodePackages.pnpm];
    remote = pkgs: with pkgs; [openssh mosh];
    full = pkgs:
      unique (concatLists (map (set: set pkgs) (
        attrValues (removeAttrs packageSets ["full"])
      )));
  };
in {
  inherit packageSets packagesFor pkgsFor resolvePiInput resolvePkgsOrSystem;
  packages = {
    inherit packagesFor pkgsFor resolvePiInput resolvePkgsOrSystem specSource;
    construction = {inherit hiPrio makeBinPath packagesFor pkgsFor;};
    predicates = {inherit isLocalSource isRuntimeSpec;};
    resolution = {
      inherit resolvePiInput resolvePkgsOrSystem specSource;
      ofPiInput = resolvePiInput;
      ofPkgsOrSystem = resolvePkgsOrSystem;
    };
    sets = packageSets;
  };
}
