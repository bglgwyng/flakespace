{
  description = "Description for the project";

  inputs = {
    flake-parts.url = "github:hercules-ci/flake-parts";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    inputs@{ self, flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
        "x86_64-darwin"
      ];
      perSystem =
        {
          config,
          self',
          inputs',
          pkgs,
          system,
          ...
        }:
        let
          inherit (pkgs) lib;
          isFlakePath =
            name:
            let
              flake-nix-path = ./. + "/${name}/flake.nix";
              flake-lock-path = ./. + "/${name}/flake.lock";
            in
            builtins.pathExists flake-nix-path && builtins.pathExists flake-lock-path;
          flakeDirs = lib.pipe (builtins.readDir ./.) [
            (lib.filterAttrs (name: _: isFlakePath name))
          ];
          getFlakeOutputs =
            absolutePath:
            let
              flake-lock = (builtins.fromJSON (builtins.readFile "${absolutePath}/flake.lock"));
            in
            ((import ./lib/eval-flake.nix) {
              flake-nix = (import "${absolutePath}/flake.nix");
              rootInputs = import ./lib/resolve-inputs.nix {
                inherit flake-lock;
                node-overrides = pkgs.lib.filterAttrs (
                  name: _: flake-lock.nodes.root.inputs ? "${name}"
                ) flakeOutputs;
              };
            });
          flakeOutputs = builtins.mapAttrs (
            name: _: getFlakeOutputs "${builtins.getEnv "PWD"}/${name}"
          ) flakeDirs;
        in
        {
          packages = builtins.foldl' (acc: set: acc // set) { } (
            builtins.attrValues (builtins.mapAttrs (_: outputs: outputs.packages.${system}) flakeOutputs)
          );
          devShells.default = pkgs.mkShell { };
        };
    };
}
