#!/bin/bash
set -euo pipefail
out="${1:?Specify output dictionary file}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# Sources are pinned to commits so that every build ships the same dictionary.
base=https://raw.githubusercontent.com/martakert/hyspell/552ec8ea46af3113b39bf4f7191e64f6675c7863
keyman=https://raw.githubusercontent.com/dotland/lexical-model-hy/c98cca61563044e4607164ba9ee3d36774dc87ca
fetch() { curl --fail --location --retry 3 --connect-timeout 20 --max-time 180 "$1" -o "$2"; }
fetch "$base/hy_AM.dic" "$work/hy.dic"
fetch "$base/hy_AM.aff" "$work/hy.aff"
fetch "$keyman/dotland.hy.armenian/source/wordlist.tsv" "$work/ranked.tsv"
fetch "$keyman/LICENSE" "$(dirname "$out")/KEYMAN_WORDLIST_LICENSE.txt"
python3 "$(dirname "$0")/merge_armenian_dictionaries.py" "$work/hy.dic" "$work/ranked.tsv" "$out" "$work/hy.aff"
# Eastern Armenian corpus: extract adjacent word pairs from sentence text, not user messages.
corpus=https://raw.githubusercontent.com/UniversalDependencies/UD_Armenian-ArmTDP/a9715acf24ed8d75aaea31f12fe0465d6e6679dd
for split in train dev test; do
    fetch "$corpus/hy_armtdp-ud-$split.conllu" "$work/$split.conllu"
done
fetch "$corpus/LICENSE.txt" "$(dirname "$out")/ARMTDP_LICENSE.txt"
bsut=https://raw.githubusercontent.com/UniversalDependencies/UD_Armenian-BSUT/1e2671aab67283cd88e4611ff0b606cc4cc0de68
for split in train dev test; do
    fetch "$bsut/hy_bsut-ud-$split.conllu" "$work/bsut-$split.conllu"
done
fetch "$bsut/LICENSE.txt" "$(dirname "$out")/BSUT_LICENSE.txt"
python3 "$(dirname "$0")/build_armenian_context.py" "$work/train.conllu" "$work/dev.conllu" "$work/test.conllu" "$work/bsut-train.conllu" "$work/bsut-dev.conllu" "$work/bsut-test.conllu" "$(dirname "$out")/ArmenianContext.tsv"
