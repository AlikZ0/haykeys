#!/bin/bash
# Check that a built keyboard extension contains every dictionary file and license.
set -euo pipefail
dir="${1:?Specify the built HayKeysKeyboard.appex directory}"
project="$(cd "$(dirname "$0")/.." && pwd)/HayKeys.xcodeproj/project.pbxproj"
for name in ArmenianWords.txt ArmenianFrequency.txt ArmenianContext.tsv ARMTDP_LICENSE.txt BSUT_LICENSE.txt KEYMAN_WORDLIST_LICENSE.txt ARMENIAN_DICTIONARY_NOTICE.txt; do
    test -s "$dir/$name" || { echo "Missing or empty: $dir/$name"; exit 1; }
    # The App Store archive copies files by a separate list in the Xcode project.
    grep -q "$name" "$project" || { echo "Not copied into the App Store archive: $name"; exit 1; }
done
# The keyboard uses binary search: unsorted keys would silently lose words.
for name in ArmenianWords.txt ArmenianContext.tsv; do
    cut -f1 "$dir/$name" | LC_ALL=C sort -c || { echo "Not sorted by key: $name"; exit 1; }
done
echo "Dictionary files are complete"
