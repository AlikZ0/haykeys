from pathlib import Path
from tempfile import TemporaryDirectory
from merge_armenian_dictionaries import merge

with TemporaryDirectory() as directory:
    root = Path(directory)
    base = root / 'base.dic'
    rank = root / 'rank.tsv'
    output = root / 'ArmenianWords.txt'
    base.write_text('4\nմայր/A\nքաղաք/B\nhello\nմայր\n', encoding='utf-8')
    rank.write_text('մայր\t20\nմայրիկ\t10\nքաղաք\t50\nմայր\t30\n123\t100\n', encoding='utf-8')
    merge(base, rank, output, minimum_base=2, minimum_ranked=3)
    assert output.read_text(encoding='utf-8').splitlines() == ['մայր\t2', 'մայրիկ\t3', 'քաղաք\t1']
    assert output.with_name('ArmenianFrequency.txt').read_text().splitlines() == ['քաղաք', 'մայր', 'մայրիկ']
    try:
        merge(base, rank, output, minimum_base=3)
    except ValueError:
        pass
    else:
        raise AssertionError('Truncated source accepted')
    print('PASS: dictionary merge, sorted ranks, frequency order and minimum size')

with TemporaryDirectory() as directory:
    root = Path(directory)
    base = root / 'base.dic'; aff = root / 'base.aff'
    base.write_text('1\nմայր/AB\n', encoding='utf-8')
    aff.write_text('SET UTF-8\nFLAG long\nSFX AB Y 1\nSFX AB 0 եր/CD .\nSFX CD Y 1\nSFX CD 0 ի .\n', encoding='utf-8')
    from merge_armenian_dictionaries import expand
    assert expand(base, aff) == {'մայրեր', 'մայրերի'}
    print('PASS: Armenian long flags and chained suffixes')

with TemporaryDirectory() as directory:
    from build_armenian_context import build
    root = Path(directory)
    corpus = root / 'test.conllu'
    corpus.write_text('# text = բարի օր։ բարի լույս։\n# text = բարի օր\n', encoding='utf-8')
    (root / 'ArmenianWords.txt').write_text('մայր\n', encoding='utf-8')
    output = root / 'ArmenianContext.tsv'
    build([corpus], output)
    assert output.read_text().splitlines()[0] == 'բարի\tօր\t2'
    assert 'օր\tբարի' not in output.read_text()
    assert 'լույս\t3' in (root / 'ArmenianWords.txt').read_text(encoding='utf-8').splitlines()
    assert 'մայր' in (root / 'ArmenianWords.txt').read_text(encoding='utf-8').splitlines()
    print('PASS: context counts and punctuation boundaries')

with TemporaryDirectory() as directory:
    from build_armenian_context import build
    root = Path(directory)
    first = root / 'first.conllu'; second = root / 'second.conllu'
    first.write_text('# text = բարի օր\n', encoding='utf-8')
    second.write_text('# text = բարի օր\n# text = բարի լույս\n', encoding='utf-8')
    (root / 'ArmenianWords.txt').write_text('մայր\n', encoding='utf-8')
    output = root / 'ArmenianContext.tsv'
    build([first, second], output)
    assert set(output.read_text().splitlines()) == {'բարի\tօր\t1', 'բարի\tլույս\t1'}
    print('PASS: duplicate sentences across corpora counted once')

with TemporaryDirectory() as directory:
    from build_armenian_context import build
    root = Path(directory)
    corpus = root / 'test.conllu'
    corpus.write_text('# text = ես ուզում եմ գնալ։ ես ուզում եմ խոսել\n', encoding='utf-8')
    (root / 'ArmenianWords.txt').write_text('մայր\n', encoding='utf-8')
    output = root / 'ArmenianContext.tsv'
    build([corpus], output)
    lines = output.read_text().splitlines()
    assert 'ես ուզում\tեմ\t2' in lines
    assert 'ուզում եմ\tգնալ\t1' in lines
    assert not any(line.startswith('գնալ\tես') or line.startswith('եմ գնալ\tես') for line in lines)
    # Binary search needs byte-sorted keys and adjacent, most frequent first continuations.
    keys = [line.split('\t')[0].encode('utf-8') for line in lines]
    assert keys == sorted(keys)
    words = [line.split('\t')[0].encode('utf-8') for line in (root / 'ArmenianWords.txt').read_text(encoding='utf-8').splitlines()]
    assert words == sorted(set(words))
    assert 'ուզում' in (root / 'ArmenianFrequency.txt').read_text().splitlines()
    print('PASS: trigram counts, corpus ranks and punctuation boundaries')

with TemporaryDirectory() as directory:
    from build_armenian_context import build
    root = Path(directory)
    corpus = root / 'test.conllu'
    corpus.write_text('# text = երբ տո՞ւն հասնես զանգիր։ հետո գրիր\n', encoding='utf-8')
    (root / 'ArmenianWords.txt').write_text('մայր\n', encoding='utf-8')
    output = root / 'ArmenianContext.tsv'
    build([corpus], output)
    lines = output.read_text().splitlines()
    assert 'երբ տուն հասնես\tզանգիր\t1' in lines
    assert not any('զանգիր\tհետո' in line for line in lines)
    print('PASS: four-word context, Armenian internal punctuation and sentence boundaries')
