{ lib }:

let
  formatsByExtension = {
    json = "json";
    yaml = "yaml";
    yml = "yaml";
    toml = "toml";
    plist = "plist";
  };

  plistKeyPath =
    path: lib.escapeShellArg (lib.concatMapStringsSep "." (lib.replaceStrings [ "." ] [ "\\." ]) path);

  plistOperations =
    path: value:
    if builtins.isAttrs value then
      lib.optional (path != [ ]) "ensureDictionary ${plistKeyPath path}"
      ++ lib.concatLists (lib.mapAttrsToList (key: plistOperations (path ++ [ key ])) value)
    else
      [ "setValue ${plistKeyPath path} ${lib.escapeShellArg (builtins.toJSON value)}" ];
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

  settingsFile =
    pkgs: format: settings:
    if format == "plist" then
      pkgs.writeText "config-merge-settings.sh" (lib.concatLines (plistOperations [ ] settings))
    else
      (pkgs.formats.json { }).generate "config-merge-settings.json" settings;

  mergeFileScript =
    pkgs:
    pkgs.writeShellScript "config-merge-file" ''
      set -euo pipefail
      export PATH=${
        lib.makeBinPath [
          pkgs.yq-go
          pkgs.coreutils
        ]
      }:/usr/bin:$PATH
      [ -e "$1" ] || exit 0
      target=$(realpath "$1") format="$2" settings="$3" onChange="''${4:-}"

      merged=$(mktemp "$target.XXXXXX")
      trap 'rm -f "$merged"' EXIT

      case "$format" in
        plist)
          ensureDictionary() { [ "$(plutil -type "$1" "$merged" 2>/dev/null)" = dictionary ] || plutil -replace "$1" -dictionary "$merged"; }
          setValue() { plutil -replace "$1" -json "$2" "$merged"; }
          normalize() { plutil -p "$1"; }
          cp "$target" "$merged"
          source "$settings"
          ;;
        *)
          normalize() { yq -p "$format" -o json -I0 'sort_keys(..)' "$1"; }
          SETTINGS="$settings" yq -p "$format" -o "$format" '. * (load(strenv(SETTINGS)) | ... style="")' "$target" > "$merged"
          ;;
      esac

      [ "$(normalize "$target")" = "$(normalize "$merged")" ] && exit 0

      echo "merging settings into $target"
      chown --reference="$target" "$merged"
      chmod --reference="$target" "$merged"
      mv "$merged" "$target"
      [ -z "$onChange" ] || "$onChange"
    '';

  mergeScript =
    pkgs: files:
    let
      mergeFile = mergeFileScript pkgs;
      mergeCommand =
        path: entry:
        let
          format = formatOf path entry;
        in
        "${
          lib.escapeShellArgs [
            mergeFile
            path
            format
            (settingsFile pkgs format entry.settings)
            (lib.optionalString (entry.onChange != "") (
              pkgs.writeShellScript "config-merge-on-change" entry.onChange
            ))
          ]
        } || echo ${lib.escapeShellArg "warning: merging ${path} failed"}";
    in
    pkgs.writeShellScript "config-merges" (
      lib.concatStringsSep "\n" (lib.mapAttrsToList mergeCommand files)
    );
}
