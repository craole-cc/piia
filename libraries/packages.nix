{
  lib,
  inputs,
  paths,
  ...
}: let
  inherit (lib.attrsets) genAttrs recursiveUpdate;
  inherit (lib.strings) isAttrs isString makeBinPath;
  inherit (lib.trivial) seq;
  inherit (lib.meta) hiPrio;

  forAllSystems = {
    systems ? [
      "aarch64-darwin"
      "aarch64-linux"
      "x86_64-linux"
    ],
  }:
    genAttrs systems;

  pkgsFor = system: inputs.nixpkgs.legacyPackages.${system};

  packagesFor = {
    system ? null,
    pkgs ? null,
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

  mkLix = argument:
    import paths.libraries {
      inherit inputs paths;
      lib =
        if isString argument
        then (resolvePkgsOrSystem {system = argument;}).pkgs.lib
        else if isAttrs argument && argument ? lib
        then argument.lib
        else if isAttrs argument && (argument ? system || argument ? pkgs)
        then
          (resolvePkgsOrSystem {
            system = argument.system or null;
            pkgs = argument.pkgs or null;
          }).pkgs.lib
        else argument;
    };

  mkArgs = {
    system ? null,
    pkgs ? null,
    extraArgs ? {},
    ...
  } @ args: let
    resolved =
      (resolvePkgsOrSystem {inherit system pkgs;})
      // {
        args = recursiveUpdate args extraArgs;
      };
  in
    seq resolved.pkgs (
      recursiveUpdate {
        inherit paths inputs;
        inherit (resolved) pkgs system;
        lix = mkLix {inherit (resolved) pkgs system;};
        skills =
          lib.collections.skills.for
          (packagesFor {inherit (resolved) pkgs;}).pi.config.skills;
      }
      resolved.args
    );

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

  flakes = {
    inherit forAllSystems mkArgs mkLix packagesFor pkgsFor resolvePiInput resolvePkgsOrSystem;
    systems = {
      forAll = forAllSystems;
    };
    libraries = {
      inherit mkLix;
    };
    packages = recursiveUpdate packages {
      construction = {
        inherit (lib) hiPrio;
      };
      inherit mkArgs packagesFor pkgsFor resolvePkgsOrSystem;
    };
  };

  packages = {
    inherit mkArgs packagesFor pkgsFor resolvePiInput resolvePkgsOrSystem;
    construction = {inherit hiPrio makeBinPath mkArgs packagesFor pkgsFor;};
    resolution = {
      inherit resolvePiInput resolvePkgsOrSystem;
      ofPiInput = resolvePiInput;
      ofPkgsOrSystem = resolvePkgsOrSystem;
    };
  };
in {
  inherit
    forAllSystems
    mkArgs
    mkLix
    packagesFor
    pkgsFor
    resolvePiInput
    resolvePkgsOrSystem
    flakes
    packages
    ;
}
