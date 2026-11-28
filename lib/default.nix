{ lib }:

let
  formatsByExtension = {
    json = "json";
    yaml = "yaml";
    yml = "yaml";
    toml = "toml";
  };
in
rec {
  formats = lib.unique (lib.attrValues formatsByExtension);

  formatOf =
    path: entry:
    if entry.format != null then
      entry.format
    else
      formatsByExtension.${lib.last (lib.splitString "." path)}
      or (throw "configMerges: cannot infer the format of ${path}, set `format`");

  mergeFileScript =
    pkgs:
    pkgs.writeShellScript "config-merge-file" ''
      set -euo pipefail
      export PATH=${
        lib.makeBinPath [
          pkgs.yq-go
          pkgs.coreutils
        ]
      }
      [ -e "$1" ] || exit 0
      target=$(realpath "$1") format="$2"
      export SETTINGS="$3"

      merge() { yq -p "$format" -o "$format" '. * (load(strenv(SETTINGS)) | ... style="")' "$target"; }
      normalize() { yq -p "$format" -o json -I0 'sort_keys(..)'; }

      [ "$(normalize < "$target")" = "$(merge | normalize)" ] && exit 0

      echo "merging settings into $target"
      merged=$(mktemp "$target.XXXXXX")
      merge > "$merged"
      chown --reference="$target" "$merged"
      chmod --reference="$target" "$merged"
      mv "$merged" "$target"
    '';

  mergeScript =
    pkgs: files:
    let
      jsonFormat = pkgs.formats.json { };
      mergeFile = mergeFileScript pkgs;
      mergeCommand =
        path: entry:
        "${
          lib.escapeShellArgs [
            mergeFile
            path
            (formatOf path entry)
            (jsonFormat.generate "config-merge-settings.json" entry.settings)
          ]
        } || echo ${lib.escapeShellArg "warning: merging ${path} failed"}";
    in
    pkgs.writeShellScript "config-merges" (
      lib.concatStringsSep "\n" (lib.mapAttrsToList mergeCommand files)
    );
}
