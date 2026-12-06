"""Build bounded adjacent-word frequency data from the CC BY-SA 4.0 ArmTDP corpus."""
import re
import sys
from collections import Counter
from pathlib import Path
from merge_armenian_dictionaries import normalize


def build(paths, output):
    words, pairs = Counter(), Counter()
    seen_sentences = set()
    for path in paths:
        for line in path.read_text(encoding='utf-8-sig').splitlines():
            if not line.startswith('# text = '): continue
            sentence = line[len('# text = '):].strip()
            if sentence in seen_sentences: continue
            seen_sentences.add(sentence)
            previous = ''
            for token in re.findall(r'[^\W\d_]+|[^\s]', line[len('# text = '):], flags=re.UNICODE):
                word = normalize(token)
                if word:
                    words[word] += 1
                    if previous: pairs[previous, word] += 1
                previous = word
    if not words: raise ValueError('Empty ArmTDP corpus')
    selected = sorted(pairs, key=lambda pair: (-pairs[pair], pair))[:75000]
    output.write_text(''.join(f'{a}\t{b}\t{pairs[a,b]}\n' for a,b in selected), encoding='utf-8')
    # Add attested surface forms to the lexicon; do not displace existing entries.
    lexicon = output.with_name('ArmenianWords.txt')
    existing = set(lexicon.read_text(encoding='utf-8').splitlines())
    existing.update(sorted(words.keys()-existing, key=lambda w: (-words[w], w))[:max(0, 300000-len(existing))])
    lexicon.write_text('\n'.join(sorted(existing))+'\n', encoding='utf-8')
    print(f'ArmTDP: {len(words)} observed forms, {len(selected)} adjacent word pairs, final lexicon {len(existing)}')

if __name__ == '__main__':
    build([Path(p) for p in sys.argv[1:-1]], Path(sys.argv[-1]))
