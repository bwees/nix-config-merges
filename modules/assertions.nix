{ config, lib, ... }:

let
  relativePaths = lib.filter (path: !lib.hasPrefix "/" path) (lib.attrNames config.configMerges);
in
{
  config.assertions = [
    {
      assertion = relativePaths == [ ];
      message = "configMerges paths must be absolute: ${lib.concatStringsSep ", " relativePaths}";
    }
  ];
}
