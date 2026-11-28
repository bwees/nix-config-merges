{
  description = "Deep-merge Nix settings into JSON, YAML and TOML files that programs also write to";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "aarch64-darwin"
        "x86_64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      lib = import ./lib { inherit (nixpkgs) lib; };

      darwinModules.default = ./modules/darwin.nix;
      nixosModules.default = ./modules/nixos.nix;

      checks = forAllSystems (pkgs: {
        merge = import ./checks/merge.nix {
          inherit pkgs;
          configMergeLib = self.lib;
        };
        nixos = import ./checks/nixos.nix {
          inherit pkgs nixpkgs;
          module = self.nixosModules.default;
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
