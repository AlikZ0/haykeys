#!/bin/bash
set -euo pipefail

if [[ "$(uname -s)" == "Darwin" ]]; then
    compiler=(xcrun swiftc)
else
    compiler=(swiftc)
fi

haykeys_root="$(cd "$(dirname "$0")/.." && pwd)"
haykeys_tests_dir="$(mktemp -d "${TMPDIR:-/tmp}/haykeys-core.XXXXXX")"
trap 'rm -rf "$haykeys_tests_dir"' EXIT

"${compiler[@]}" -swift-version 5 \
    "$haykeys_root/Core/KeyboardLayout.swift" \
    "$haykeys_root/Core/KeyboardState.swift" \
    "$haykeys_root/Core/WordSuggestions.swift" \
    "$haykeys_root/Core/ClipboardHistory.swift" \
    "$haykeys_root/Core/KeyboardSettings.swift" \
    "$haykeys_root/Tests/main.swift" \
    -o "$haykeys_tests_dir/core-checks"
"$haykeys_tests_dir/core-checks"
