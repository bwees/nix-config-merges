{ pkgs, configMergeLib }:

let
  merge = configMergeLib.mergeFileScript pkgs;
  fixtures = ./fixtures;
  settings = "${fixtures}/settings.json";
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

  touch $out
''
