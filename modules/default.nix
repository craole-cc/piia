{
  inputs,
  nixpkgs,
}: {
  default = {
    imports = [
      ./core.nix
      ./skills.nix
    ];
  };
  integration = import ./integrations {inherit inputs nixpkgs;};
}
