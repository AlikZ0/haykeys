#!/bin/bash
set -euo pipefail
out="${1:?Specify output dictionary file}"
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
curl --fail --location --retry 3 --connect-timeout 20 --max-time 180 https://raw.githubusercontent.com/martakert/hyspell/main/hy_AM.dic -o "$tmp"
python3 - "$tmp" "$out" <<'PY'
import sys,unicodedata
from pathlib import Path
lines=Path(sys.argv[1]).read_text(encoding='utf-8-sig').splitlines()
words=set()
for line in lines[1:]:
    word=unicodedata.normalize('NFC',line.split('/')[0].split()[0].lower()) if line.strip() else ''
    if word and all(0x531<=ord(c)<=0x587 and c.isalpha() for c in word): words.add(word)
assert len(words)>=40000, f'Unexpectedly small Armenian dictionary: {len(words)}'
Path(sys.argv[2]).write_text('\n'.join(sorted(words))+'\n',encoding='utf-8')
print(f'Armenian dictionary: {len(words)} unique base words')
PY
