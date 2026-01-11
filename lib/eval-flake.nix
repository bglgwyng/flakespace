{
  flake-nix,
  rootInputs,
}:
let
  # Fetch a locked node based on its lock info, returns the root path

  # Root flake's self with full metadata
  self = flake-nix.outputs (rootInputs // { inherit self; }) // {
    _type = "flake";
    inputs = rootInputs;
  };

in
self
