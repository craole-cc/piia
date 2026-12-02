{mkArgs}: {
  homeModules.default = import ./home.nix {inherit mkArgs;};
  nixosModules.default = import ./system.nix {inherit mkArgs;};
  darwinModules.default = import ./system.nix {inherit mkArgs;};
}
