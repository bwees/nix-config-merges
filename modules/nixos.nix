{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.configMerges;
  configMergeLib = import ../lib { inherit lib; };
in
{
  imports = [
    ./options.nix
    ./assertions.nix
  ];

  config.system.activationScripts.configMerges = lib.mkIf (cfg != { }) {
    deps = [ "users" ];
    text = ''
      echo "merging config files..."
      ${configMergeLib.mergeScript pkgs cfg}
    '';
  };
}
