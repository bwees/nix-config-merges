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

  config.system.activationScripts.postActivation.text = lib.mkIf (cfg != { }) ''
    echo "merging config files..."
    ${configMergeLib.mergeScript pkgs cfg}
  '';
}
