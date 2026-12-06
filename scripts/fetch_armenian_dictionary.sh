#!/bin/bash
set -euo pipefail
out="${1:?Specify output dictionary file}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
base=https://raw.githubusercontent.com/martakert/hyspell/main
keyman=https://raw.githubusercontent.com/dotland/lexical-model-hy/main
fetch() { curl --fail --location --retry 3 --connect-timeout 20 --max-time 180 "$1" -o "$2"; }
fetch "$base/hy_AM.dic" "$work/hy.dic"
fetch "$keyman/dotland.hy.armenian/source/wordlist.tsv" "$work/ranked.tsv"
fetch "$keyman/LICENSE" "$(dirname "$out")/KEYMAN_WORDLIST_LICENSE.txt"
python3 "$(dirname "$0")/merge_armenian_dictionaries.py" "$work/hy.dic" "$work/ranked.tsv" "$out"
