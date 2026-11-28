{
  pkgs,
  nixpkgs,
  module,
}:

let
  inherit (nixpkgs) lib;

  evalWith =
    configMerges:
    (lib.nixosSystem {
      modules = [
        module
        {
          nixpkgs.hostPlatform = "x86_64-linux";
          fileSystems."/" = {
            device = "none";
            fsType = "tmpfs";
          };
          boot.loader.grub.enable = false;
          system.stateVersion = "25.11";
          inherit configMerges;
        }
      ];
    }).config;

  failedMergeAssertions =
    config: lib.filter (a: !a.assertion && lib.hasPrefix "configMerges" a.message) config.assertions;

  absolute = evalWith { "/etc/app/config.json".settings.a = 1; };
  relative = evalWith { "app/config.json".settings.a = 1; };
  plist = evalWith { "/etc/app/config.plist".settings.a = 1; };
  empty = evalWith { };
in
assert lib.hasInfix "config-merges" absolute.system.activationScripts.configMerges.text;
assert failedMergeAssertions absolute == [ ];
assert failedMergeAssertions relative != [ ];
assert failedMergeAssertions plist != [ ];
assert !(empty.system.activationScripts ? configMerges);
pkgs.runCommand "config-merges-nixos-eval" { } "touch $out"
