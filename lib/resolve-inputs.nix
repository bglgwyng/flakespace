{
  flake-lock,
  fetchLockedNode ? import ./fetch-locked-node.nix flake-lock,
  node-overrides ? { },
}:
assert 5 <= flake-lock.version && flake-lock.version <= 7;
let

  # Resolve follows path to get the actual node name
  resolveInputRef =
    nodeName: inputRef:
    if builtins.isList inputRef then
      let
        resolveFollows =
          path: currentNode:
          if path == [ ] then
            currentNode
          else
            let
              nextNodeName = flake-lock.nodes.${currentNode}.inputs.${builtins.head path};
              actualName =
                if builtins.isList nextNodeName then
                  builtins.elemAt nextNodeName (builtins.length nextNodeName - 1)
                else
                  nextNodeName;
            in
            resolveFollows (builtins.tail path) actualName;
      in
      resolveFollows inputRef nodeName
    else
      inputRef;

  # Build a flake input node (non-root nodes only)
  buildInputNode =
    nodeName:
    if node-overrides ? "${nodeName}" then
      node-overrides.${nodeName}
    else
      let
        node = flake-lock.nodes.${nodeName};

        sourcePath = fetchLockedNode nodeName;
        sourceFlake = import (sourcePath + "/flake.nix");

        # Build inputs for this node
        inputs = builtins.mapAttrs (inputName: inputRef: inputCache.${resolveInputRef nodeName inputRef}) (
          node.inputs or { }
        );

        # The self-referential outputs
        self =
          (if sourceFlake ? outputs then sourceFlake.outputs (inputs // { inherit self; }) else { })
          // {
            _type = "flake";
            outPath = sourcePath;
            inherit inputs;
          };
      in
      self;

  # Memoization cache for input nodes (excludes root)
  inputCache = builtins.mapAttrs (nodeName: _: buildInputNode nodeName) (
    removeAttrs flake-lock.nodes [ flake-lock.root ]
  );
  rootNode = flake-lock.nodes.${flake-lock.root};
in
builtins.mapAttrs (inputName: inputRef: inputCache.${resolveInputRef flake-lock.root inputRef}) (
  rootNode.inputs or { }
)
