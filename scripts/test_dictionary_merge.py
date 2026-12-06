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
    assert set(output.read_text().splitlines()) == {'մայր', 'մայրիկ', 'քաղաք'}
    assert output.with_name('ArmenianFrequency.txt').read_text().splitlines() == ['քաղաք', 'մայր', 'մայրիկ']
    try:
        merge(base, rank, output, minimum_base=3)
    except ValueError:
        pass
    else:
        raise AssertionError('Truncated source accepted')
    print('PASS: dictionary merge, deduplication, frequency order and minimum size')
