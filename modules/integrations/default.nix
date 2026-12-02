{mkArgs}: {
  nixosModules.default = import ./core.nix {inherit mkArgs;};
  darwinModules.default = import ./core.nix {inherit mkArgs;};
  homeModules.default = import ./home.nix {inherit mkArgs;};
}
