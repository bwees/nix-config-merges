{ pkgs, configMergeLib }:

let
  inherit (pkgs) lib;
  merge = configMergeLib.mergeFileScript pkgs;
  fixtures = ./fixtures;
  settings = "${fixtures}/settings.json";
  plistSettings = configMergeLib.settingsFile pkgs "plist" (
    lib.importJSON settings // { "dot.key" = "d"; }
  );
  touchMarker = pkgs.writeShellScript "touch-marker" ''touch "$PWD/changed"'';

  plistTests = ''
    echo "merges plist"
    install -m 640 ${fixtures}/input.plist target.plist
    ${merge} "$PWD/target.plist" plist ${plistSettings}
    diff -u <(/usr/bin/plutil -p ${fixtures}/expected.plist) <(/usr/bin/plutil -p target.plist)
    [ "$(stat -c %a target.plist)" = 640 ]

    echo "leaves a merged plist untouched"
    cp target.plist before.plist
    ${merge} "$PWD/target.plist" plist ${plistSettings}
    cmp before.plist target.plist

    echo "keeps binary plists binary"
    cp ${fixtures}/input.plist binary.plist
    chmod 644 binary.plist
    /usr/bin/plutil -convert binary1 binary.plist
    ${merge} "$PWD/binary.plist" plist ${plistSettings}
    [ "$(head -c 6 binary.plist)" = bplist ]
    diff -u <(/usr/bin/plutil -p ${fixtures}/expected.plist) <(/usr/bin/plutil -p binary.plist)
  '';
in
pkgs.runCommand "config-merges-merge" { } ''
  set -euo pipefail

  for format in json yaml toml; do
    echo "merges $format"
    install -m 640 ${fixtures}/input.$format target.$format
    ${merge} "$PWD/target.$format" $format ${settings}
    diff -u ${fixtures}/expected.$format target.$format
    [ "$(stat -c %a target.$format)" = 640 ]
  done

  echo "leaves a file with matching content untouched despite formatting"
  cp ${fixtures}/already-merged.json target.json
  ${merge} "$PWD/target.json" json ${settings}
  cmp ${fixtures}/already-merged.json target.json

  echo "skips missing files"
  ${merge} "$PWD/missing.json" json ${settings}
  [ ! -e missing.json ]

  echo "writes through symlinks"
  install -m 644 ${fixtures}/input.json real.json
  ln -s real.json link.json
  ${merge} "$PWD/link.json" json ${settings}
  [ -L link.json ]
  diff -u ${fixtures}/expected.json real.json

  echo "runs onChange only when the file changes"
  install -m 644 ${fixtures}/input.json target.json
  ${merge} "$PWD/target.json" json ${settings} ${touchMarker}
  [ -e changed ]
  rm changed
  ${merge} "$PWD/target.json" json ${settings} ${touchMarker}
  [ ! -e changed ]

  ${lib.optionalString pkgs.stdenv.isDarwin plistTests}

  touch $out
''
