#!/bin/bash
set -euo pipefail
[[ $(uname -s) == Darwin ]] || { echo 'Requires macOS and Xcode'; exit 1; }
root=$(cd "$(dirname "$0")/.." && pwd)
team=${1:?Apple Developer Team ID required}
privacy=${2:?Public HTTPS privacy policy URL required}
[[ $privacy == https://* ]] || { echo 'Use a public HTTPS privacy policy URL'; exit 1; }
archive=${3:-$root/artifacts/HayKeys.xcarchive}
mkdir -p "$(dirname "$archive")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
bash "$root/scripts/fetch_armenian_dictionary.sh" "$work/ArmenianWords.txt"
cp "$root/ARMENIAN_DICTIONARY_NOTICE.txt" "$work/"
python3 - "$work" <<'PY'
import json, sys
from pathlib import Path
p=Path(sys.argv[1]); words=len(set((p/'ArmenianWords.txt').read_text().splitlines())); sequences=sum(bool(x.strip()) for x in (p/'ArmenianContext.tsv').read_text().splitlines()); assert words>=5000 and sequences>0
(p/'ArmenianDictionaryStats.json').write_text(json.dumps(dict(words=words,sequences=sequences)))
PY
xcodebuild -project "$root/HayKeys.xcodeproj" -scheme HayKeys -configuration Release -destination 'generic/platform=iOS' -archivePath "$archive" DEVELOPMENT_TEAM="$team" CODE_SIGN_STYLE=Automatic ENABLE_USER_SCRIPT_SANDBOXING=NO HAYKEYS_RELEASE_RESOURCES="$work" HAYKEYS_PRIVACY_URL="$privacy" archive
app="$archive/Products/Applications/HayKeys.app"
for name in ArmenianWords.txt ArmenianContext.tsv ARMTDP_LICENSE.txt BSUT_LICENSE.txt KEYMAN_WORDLIST_LICENSE.txt ARMENIAN_DICTIONARY_NOTICE.txt; do test -s "$app/PlugIns/HayKeysKeyboard.appex/$name"; done
test -s "$app/ArmenianDictionaryStats.json"
codesign --verify --deep --strict "$app"
echo "Archive ready for Xcode Organizer validation: $archive"
