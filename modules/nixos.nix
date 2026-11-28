{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.configMerges;
  configMergeLib = import ../lib { inherit lib; };
  plistPaths = lib.filter (path: configMergeLib.formatOf path cfg.${path} == "plist") (
    lib.attrNames cfg
  );
in
{
  imports = [
    ./options.nix
    ./assertions.nix
  ];

  config = {
    assertions = [
      {
        assertion = plistPaths == [ ];
        message = "configMerges: plist is only supported on nix-darwin: ${lib.concatStringsSep ", " plistPaths}";
      }
    ];

    system.activationScripts.configMerges = lib.mkIf (cfg != { }) {
      deps = [ "users" ];
      text = ''
        echo "merging config files..."
        ${configMergeLib.mergeScript pkgs cfg}
      '';
    };
  };
}
