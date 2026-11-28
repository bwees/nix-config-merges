{ lib, pkgs, ... }:

let
  configMergeLib = import ../lib { inherit lib; };
in
{
  options.configMerges = lib.mkOption {
    default = { };
    description = ''
      Settings deep-merged at activation into config files that programs also write to, keyed by absolute path.
      Declared keys win, arrays are replaced and undeclared keys are kept.
      Removing a key here does not remove it from the file. Files that do not exist yet are skipped.
    '';
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          settings = lib.mkOption {
            type = (pkgs.formats.json { }).type;
            description = "Keys to merge into the file.";
          };
          format = lib.mkOption {
            type = lib.types.nullOr (lib.types.enum configMergeLib.formats);
            default = null;
            description = "File format. Inferred from the file extension when null. `plist` is nix-darwin only.";
          };
          onChange = lib.mkOption {
            type = lib.types.lines;
            default = "";
            description = "Shell commands run as root after the file is rewritten. Not run when the file is unchanged.";
          };
        };
      }
    );
  };
}
