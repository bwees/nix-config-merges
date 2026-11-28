# nix-config-merges

Deep-merges settings from Nix into JSON, YAML and TOML files that programs also write to, at activation time.

- Declared keys win, arrays are replaced, undeclared keys are kept.
- Removing a key from Nix does not remove it from the file.
- Files that do not exist yet are skipped.
- The file is only rewritten when its content would change. Formatting differences do not count.
- Ownership and mode are preserved. Symlinks are written through.

Merging is done with [yq](https://github.com/mikefarah/yq).

## Usage

```nix
{
  inputs.config-merges = {
    url = "github:bwees/nix-config-merges";
    inputs.nixpkgs.follows = "nixpkgs";
  };
}
```

Import `config-merges.darwinModules.default` (nix-darwin) or `config-merges.nixosModules.default` (NixOS), then:

```nix
configMerges."/Users/me/Library/Application Support/App/config.json".settings = {
  theme = "dark";
  editor.tabSize = 2;
};
```

The format is inferred from the extension (`.json`, `.yaml`, `.yml`, `.toml`). Set `format` for anything else.

A program that keeps its config in memory and saves it back will overwrite merged keys until it is restarted.

## Development

```sh
nix flake check
```
