{mkArgs}: {
  default = {
    imports = [
      ./core.nix
      ./skills.nix
    ];
  };
  integration = import ./integrations {inherit mkArgs;};
}
