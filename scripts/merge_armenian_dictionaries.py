"""Merge Hyspell base entries and Keyman word/frequency TSV. No runtime network."""
import sys
import re
from collections import defaultdict
import unicodedata
from pathlib import Path

def normalize(s):
    s = unicodedata.normalize('NFC', s.strip().lower())
    return s if 0 < len(s) <= 48 and all(0x531 <= ord(c) <= 0x587 and c.isalpha() for c in s) else ''

def expand(dic, aff, maximum=450000):
    """Bounded subset of Hyspell FLAG long prefix/suffix rules, including continuations.
    Not a full Hunspell engine: no compound rules or arbitrary cross-products.
    """
    rules = defaultdict(list)
    need = None
    def flags(value):
        return tuple(value[i:i+2] for i in range(0, len(value), 2))
    contents = aff.read_text(encoding='utf-8-sig').splitlines()
    if not any(line.split() == ['FLAG', 'long'] for line in contents):
        raise ValueError('Unsupported Hyspell flag format')
    for line in contents:
        parts = line.split('#', 1)[0].split()
        if not parts: continue
        if parts[0] == 'NEEDAFFIX' and len(parts) == 2: need = parts[1]
        if parts[0] not in ('PFX', 'SFX') or len(parts) < 5: continue
        kind, flag, strip, addition, condition = parts[:5]
        add, _, continuation = addition.partition('/')
        strip = '' if strip == '0' else strip
        add = '' if add == '0' else add
        regex = re.compile(('^'+condition) if kind == 'PFX' else (condition+'$'))
        rules[flag].append((kind, strip, add, flags(continuation), regex))
    if not rules: raise ValueError('No Hyspell morphology rules')
    forms = set()
    for line in dic.read_text(encoding='utf-8-sig').splitlines()[1:]:
        if not line.strip(): continue
        stem, _, raw_flags = line.split()[0].partition('/')
        if not normalize(stem): continue
        pending = [(stem, flags(raw_flags), 0)]
        seen = set()
        while pending:
            word, active, depth = pending.pop()
            state = (word, active)
            if state in seen: continue
            seen.add(state)
            if depth and need not in active:
                normalized = normalize(word)
                if normalized: forms.add(normalized)
                if len(forms) >= maximum: return forms
            if depth >= 3: continue
            for flag in active:
                for kind, strip, add, continuation, regex in rules.get(flag, ()):
                    if not regex.search(word): continue
                    if kind == 'PFX':
                        if not word.startswith(strip): continue
                        result = add + word[len(strip):]
                    else:
                        if not word.endswith(strip): continue
                        result = (word[:-len(strip)] if strip else word) + add
                    if normalize(result): pending.append((result, continuation, depth + 1))
    return forms

def write_lexicon(path, words, ranked):
    """Write sorted `word[<tab>rank]` lines for binary search in a memory map.

    Python sorts str by code point, which equals the UTF-8 byte order used on the device.
    """
    ranks = {word: index for index, word in enumerate(ranked, 1)}
    lines = (f'{word}\t{ranks[word]}\n' if word in ranks else f'{word}\n' for word in sorted(words))
    path.write_bytes(''.join(lines).encode('utf-8'))

def read_lexicon(path):
    return {line.split('\t')[0] for line in path.read_text(encoding='utf-8').splitlines() if line}

def write_ranks(path, ranked):
    path.write_bytes(('\n'.join(ranked) + '\n').encode('utf-8'))

def merge(dic, tsv, out, minimum_base=40000, minimum_ranked=10000, aff=None):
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
    forms = expand(dic, aff) if aff else set()
    combined = base | set(frequency)
    # Bound extension memory; retain corpus words and dictionary entries first.
    combined.update(sorted(forms - combined)[:max(0, 450000 - len(combined))])
    ranked = sorted(frequency, key=lambda word: (-frequency[word], word))[:150000]
    write_lexicon(out, combined, ranked)
    write_ranks(out.with_name('ArmenianFrequency.txt'), ranked)
    print(f'Hyspell {len(base)}, Keyman {len(frequency)}, morphology {len(forms)}, combined {len(combined)} unique Armenian words')

if __name__ == '__main__':
    args = [Path(p) for p in sys.argv[1:]]
    merge(*args[:3], aff=args[3] if len(args) > 3 else None)
