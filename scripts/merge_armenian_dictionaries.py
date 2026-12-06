"""Merge Hyspell base entries and Keyman word/frequency TSV. No runtime network."""
import sys
import unicodedata
from pathlib import Path

def normalize(s):
    s = unicodedata.normalize('NFC', s.strip().lower())
    return s if 0 < len(s) <= 48 and all(0x531 <= ord(c) <= 0x587 and c.isalpha() for c in s) else ''

def merge(dic, tsv, out, minimum_base=40000, minimum_ranked=10000):
    base = set()
    for line in dic.read_text(encoding='utf-8-sig').splitlines()[1:]:
        if line.strip():
            word = normalize(line.split('/')[0].split()[0])
            if word: base.add(word)
    frequency = {}
    for line in tsv.read_text(encoding='utf-8-sig').splitlines():
        fields = line.split('\t')
        if len(fields) < 2: continue
        word = normalize(fields[0])
        if not word: continue
        try: count = float(fields[1].strip())
        except ValueError: continue
        if not 0 < count < float('inf'): continue
        frequency[word] = max(count, frequency.get(word, 0))
    if len(base) < minimum_base or len(frequency) < minimum_ranked:
        raise ValueError(f'Incomplete dictionary input: Hyspell {len(base)}, Keyman {len(frequency)}')
    combined = base | set(frequency)
    out.write_text('\n'.join(sorted(combined))+'\n', encoding='utf-8')
    ranked = sorted(frequency, key=lambda word: (-frequency[word], word))
    out.with_name('ArmenianFrequency.txt').write_text('\n'.join(ranked[:50000])+'\n', encoding='utf-8')
    print(f'Hyspell {len(base)}, Keyman {len(frequency)}, combined {len(combined)} unique Armenian words')

if __name__ == '__main__':
    merge(*(Path(p) for p in sys.argv[1:]))
