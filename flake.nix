{
  description = "manyF's flake";

  inputs = {
    systems.url = "github:nix-systems/default";
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ systems, flake-parts, ... }: flake-parts.lib.mkFlake { inherit inputs; } {
    systems = import systems;

    perSystem = { pkgs, ... }: {
      devShells.default = pkgs.mkShell {
        packages = with pkgs; [
          (odin.overrideAttrs (oldAttrs: {
            version = "dev-2026-12";
            inherit (oldAttrs) src;
          }))
          ols
          gdb
        ];
      };
    };
  };
}
