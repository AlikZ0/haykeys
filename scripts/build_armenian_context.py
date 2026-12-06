"""Build bounded adjacent-word frequency data from the CC BY-SA 4.0 ArmTDP corpus."""
import re
import sys
from collections import Counter
from pathlib import Path
from merge_armenian_dictionaries import normalize


def build(paths, output):
    words, pairs, triples = Counter(), Counter(), Counter()
    seen_sentences = set()
    for path in paths:
        for line in path.read_text(encoding='utf-8-sig').splitlines():
            if not line.startswith('# text = '): continue
            sentence = line[len('# text = '):].strip()
            if sentence in seen_sentences: continue
            seen_sentences.add(sentence)
            previous = ''
            older = ''
            for token in re.findall(r'[^\W\d_]+|[^\s]', line[len('# text = '):], flags=re.UNICODE):
                word = normalize(token)
                if word:
                    words[word] += 1
                    if previous: pairs[previous, word] += 1
                    if older and previous: triples[older, previous, word] += 1
                older, previous = (previous, word) if word else ('', '')
    if not words: raise ValueError('Empty ArmTDP corpus')
    selected = sorted(pairs, key=lambda pair: (-pairs[pair], pair))[:100000]
    selected_triples = sorted(triples, key=lambda triple: (-triples[triple], triple))[:140000]
    output.write_text(''.join(f'{a}\t{b}\t{pairs[a,b]}\n' for a,b in selected) + ''.join(f'{a}\t{b}\t{c}\t{triples[a,b,c]}\n' for a,b,c in selected_triples), encoding='utf-8')
    # Add attested surface forms to the lexicon; do not displace existing entries.
    lexicon = output.with_name('ArmenianWords.txt')
    existing = set(lexicon.read_text(encoding='utf-8').splitlines())
    existing.update(sorted(words.keys()-existing, key=lambda w: (-words[w], w))[:max(0, 400000-len(existing))])
    lexicon.write_text('\n'.join(sorted(existing))+'\n', encoding='utf-8')
    ranks = output.with_name("ArmenianFrequency.txt")
    ranked = ranks.read_text(encoding="utf-8").splitlines() if ranks.exists() else []
    ranked = list(dict.fromkeys(ranked + sorted(words, key=lambda w: (-words[w], w))))[:150000]
    ranks.write_text("\n".join(ranked) + "\n", encoding="utf-8")
    print(f'Corpora: {len(words)} observed forms, {len(selected)} adjacent pairs, {len(selected_triples)} triples, final lexicon {len(existing)}')

if __name__ == '__main__':
    build([Path(p) for p in sys.argv[1:-1]], Path(sys.argv[-1]))
