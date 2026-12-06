#!/bin/bash
set -euo pipefail
out="${1:?Specify output dictionary file}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
base=https://raw.githubusercontent.com/martakert/hyspell/main
keyman=https://raw.githubusercontent.com/dotland/lexical-model-hy/main
fetch() { curl --fail --location --retry 3 --connect-timeout 20 --max-time 180 "$1" -o "$2"; }
fetch "$base/hy_AM.dic" "$work/hy.dic"
fetch "$base/hy_AM.aff" "$work/hy.aff"
fetch "$keyman/dotland.hy.armenian/source/wordlist.tsv" "$work/ranked.tsv"
fetch "$keyman/LICENSE" "$(dirname "$out")/KEYMAN_WORDLIST_LICENSE.txt"
python3 "$(dirname "$0")/merge_armenian_dictionaries.py" "$work/hy.dic" "$work/ranked.tsv" "$out" "$work/hy.aff"
# Eastern Armenian corpus: extract adjacent word pairs from sentence text, not user messages.
corpus=https://raw.githubusercontent.com/UniversalDependencies/UD_Armenian-ArmTDP/master
for split in train dev test; do
    fetch "$corpus/hy_armtdp-ud-$split.conllu" "$work/$split.conllu"
done
fetch "$corpus/LICENSE.txt" "$(dirname "$out")/ARMTDP_LICENSE.txt"
bsut=https://raw.githubusercontent.com/UniversalDependencies/UD_Armenian-BSUT/master
for split in train dev test; do
    fetch "$bsut/hy_bsut-ud-$split.conllu" "$work/bsut-$split.conllu"
done
fetch "$bsut/LICENSE.txt" "$(dirname "$out")/BSUT_LICENSE.txt"
python3 "$(dirname "$0")/build_armenian_context.py" "$work/train.conllu" "$work/dev.conllu" "$work/test.conllu" "$work/bsut-train.conllu" "$work/bsut-dev.conllu" "$work/bsut-test.conllu" "$(dirname "$out")/ArmenianContext.tsv"
