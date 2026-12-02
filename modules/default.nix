{
  inputs,
  paths ? {
    modules = ./.;
    libraries = ../libraries;
  },
  ...
}:
{
  default = {
    imports = [
      ./core.nix
      ./skills.nix
    ];
  };
  # integration = import ./integrations {inherit inputs paths;};
}
// import ./integration {inherit inputs paths;}
