import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

var assertions = 0
func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    assertions += 1
    if !condition() { fatalError("FAIL: \(message)") }
}

let letters = KeyboardLayout.letterRows.flatMap { $0 }.filter {
    $0 != KeyboardLayout.ligature && $0.unicodeScalars.allSatisfy { CharacterSet.letters.contains($0) }
}
let alphabet = Set(Array("աբգդեզէըթժիլխծկհձղճմյնշոչպջռսվտրցւփքօֆ").map(String.init))
expect(letters.count == 38, "The reference layout has 38 separate Armenian letters")
expect(Set(letters) == alphabet, "Every Armenian letter appears, including ւ, օ, ֆ")
expect(Set(letters).count == letters.count, "No duplicate letter positions")
expect(KeyboardLayout.letterRows.map(\.count) == [12, 12, 11, 10], "Reference row sizes")
expect(KeyboardLayout.letterRows[1][9] == "բ", "Reference բ position")
expect(KeyboardLayout.letterRows[3][4] == "պ", "Reference պ position")
expect(KeyboardLayout.letterRows[1][10] == "չ", "Reference չ position")
expect(KeyboardLayout.letterRows[3][7] == "շ", "Reference շ position")
expect(KeyboardLayout.letterRows[0] == ["՝", "։", "ձ", "յ", "՛", ",", "և", "«", "»", "օ", "ռ", "ժ"], "Punctuation follows the latest reference photo")
expect(KeyboardLayout.ligature == "\u{0587}", "Dedicated և inserts the Armenian ligature, not Latin E")
expect(KeyboardLayout.letterRows[1][5] == "ե", "ե remains a normal visible key")
expect(KeyboardLayout.letterRows[1][2] == "է", "է remains distinct from ե")

for (width, landscape) in [(320.0, false), (375.0, false), (390.0, false), (402.0, false), (430.0, false), (667.0, true), (874.0, true)] {
    let geometry = KeyboardGeometry(width: width, landscape: landscape)
    expect(geometry.keyWidth >= 22, "Usable key width at \(width) points")
    let available = width - 2 * geometry.sideInset
    let middle = 11 * geometry.keyWidth + 10 * geometry.keyGap + 2 * geometry.inset(for: 11)
    expect(abs(available - middle) < 0.001, "Eleven-key row keeps the same key width and stays centered")
    expect(geometry.inset(for: 12) == 0, "Full-width rows need no spacer")
}
// Shift and Delete are wider than letters and further away, but the letters beside them stay readable.
for (width, landscape) in [(320.0, false), (375.0, false), (390.0, false), (402.0, false), (430.0, false), (667.0, true), (874.0, true)] {
    let g = KeyboardGeometry(width: width, landscape: landscape)
    let count = KeyboardLayout.letterRows[3].count
    let letter = g.edgeRowKeyWidth(for: count), edge = letter * KeyboardGeometry.edgeKeyRatio(for: count)
    let row = 2 * (edge + g.edgeKeyGap) + Double(count) * letter + Double(count - 1) * g.edgeRowGap
    expect(abs(row - (width - 2 * g.sideInset)) < 0.001, "Shift row fills the width at \(width) points")
    expect(edge >= 1.3 * g.keyWidth, "Shift and Delete are clearly wider than a letter of the full rows at \(width) points")
    expect(g.edgeKeyGap >= 2 * g.keyGap, "Shift and Delete stand apart from the letters at \(width) points")
    expect(letter >= 0.92 * g.keyWidth, "Letters beside Shift keep almost the usual width at \(width) points")
    // The widest lowercase letter of this row, պ, takes up to 0.86 em.
    expect(letter >= 0.86 * LetterSize.medium.points(narrow: g.narrow, landscape: landscape), "Default letters are not scaled down at \(width) points")
    expect(g.edgeRowKeyWidth(for: KeyboardLayout.numberRows[2].count) >= edge, "Delete is not narrower on the numeric page")
    expect(KeyboardLayout.symbolRows[2].count == count, "Symbols use the same Shift row proportions")
    // Larger digits still fit: @ takes about one em in width, brackets about one em in height.
    let digits = LetterSize.medium.symbolPoints(narrow: g.narrow, landscape: landscape)
    let digitHeight = (KeyboardLayout.preferredHeight(for: .numbers, geometry: g) - 8 - 3 * (landscape ? 5 : 8)) / 4
    expect(digits > LetterSize.medium.points(narrow: g.narrow, landscape: landscape), "Digits are larger than letters")
    expect(digits <= (width - 2 * g.sideInset - 9 * g.keyGap) / 10 && 1.19 * digits <= digitHeight - 2, "Digits fit their keys at \(width) points")
}
// Key pop-ups stay inside the keyboard and, wherever iOS leaves room, show the character above the key.
for (width, landscape) in [(320.0, false), (375.0, false), (430.0, false), (667.0, true), (874.0, true)] {
    let g = KeyboardGeometry(width: width, landscape: landscape)
    for (page, accessory, search) in [(KeyboardPage.letters, false, false), (.letters, false, true), (.letters, true, false), (.numbers, false, false), (.symbols, false, false)] {
        let rows = KeyboardLayout.visibleRows(for: page), letters = page == .letters
        let top = letters ? g.contentTop(hasAccessory: accessory, compactSearch: search) : 8, gap = letters ? g.rowGap : (landscape ? 5 : 8)
        let total = letters ? g.contentHeight(hasAccessory: accessory, compactSearch: search) : KeyboardLayout.preferredHeight(for: page, geometry: g)
        let height = (total - top - gap * Double(rows.count)) / Double(rows.count + 1)
        let font = letters ? LetterSize.medium.points(narrow: g.narrow, landscape: landscape) : LetterSize.medium.symbolPoints(narrow: g.narrow, landscape: landscape)
        for (index, row) in rows.enumerated() {
            let shiftRow = index == rows.count - 1
            let inset = letters ? g.inset(for: row.count) : 0
            let plain = (width - 2 * (g.sideInset + inset) - Double(row.count - 1) * g.keyGap) / Double(row.count)
            let keyWidth = shiftRow ? g.edgeRowKeyWidth(for: row.count) : plain
            let first = shiftRow ? g.sideInset + keyWidth * KeyboardGeometry.edgeKeyRatio(for: row.count) + g.edgeKeyGap : g.sideInset + inset
            for x in [first, (width - keyWidth) / 2, width - first - keyWidth] {
                let key = CGRect(x: x, y: top + Double(index) * (height + gap), width: keyWidth, height: height)
                let c = KeyCalloutGeometry(key: key, keyFontSize: CGFloat(font), keyboardWidth: CGFloat(width))
                let place = "\(page), row \(index + 1) at \(width) points"
                expect(c.head.minX >= 2 && c.head.maxX <= CGFloat(width) - 2 && c.head.minY >= 2, "Pop-up is not cut off: \(place)")
                expect(c.head.minX <= key.minX && c.head.maxX >= key.maxX && c.head.width >= key.width + 12, "Pop-up is wider than its key: \(place)")
                expect(abs((c.stem ?? c.head).maxY - key.maxY) < 0.001, "Pop-up does not cover the row below: \(place)")
                expect(c.fontSize >= 1.2 * CGFloat(font) && 1.2 * c.fontSize <= c.text.height, "Character is larger and not cut off: \(place)")
                // Half the height of a capital letter is about 0.36 em.
                expect(index == 0 && !accessory || c.text.midY + 0.36 * c.fontSize <= key.minY, "Character is above the key: \(place)")
            }
        }
    }
}
expect(KeyboardGeometry(width: 402, landscape: false).preferredHeight == 213, "Modern iPhone height includes taller keys and no extra footer")
expect(KeyboardGeometry(width: 320, landscape: false).preferredHeight == 213, "Compact iPhone layout")
expect(KeyboardGeometry(width: 874, landscape: true).preferredHeight == 188, "Landscape layout")

// Regression: a field's light/default request must not override a dark interface.
expect(KeyboardTheme.resolve(interfaceIsDark: true, fieldRequestsDark: false) == .dark, "Dark interface wins over light/default field request")
expect(KeyboardTheme.resolve(interfaceIsDark: true, fieldRequestsDark: true) == .dark, "Both dark signals")
expect(KeyboardTheme.resolve(interfaceIsDark: false, fieldRequestsDark: true) == .dark, "Field requests dark inside light interface")
expect(KeyboardTheme.resolve(interfaceIsDark: false, fieldRequestsDark: false) == .light, "Light mode returns after leaving dark mode")

var state = KeyboardState()
expect(state.output(for: "ա") == "ա", "Lowercase by default")
expect(state.output(for: KeyboardLayout.ligature) == "և", "և stays available without Shift or suggestions")
state.tapShift(at: 100)
expect(state.shift == .once && state.output(for: "ա") == "Ա", "One-shot Shift")
expect(state.output(for: "ե") == "Ե", "Shift produces Armenian Ե")
state.didInsert("։")
expect(state.shift == .once, "Punctuation does not consume Shift")
state.didInsert("Ա")
expect(state.shift == .off, "A letter consumes one-shot Shift")
state.tapShift(at: 200)
state.tapShift(at: 200.2)
expect(state.shift == .locked, "A double tap enables Caps Lock")
state.didInsert("ԱԲ")
expect(state.shift == .locked, "Caps Lock survives letter input")
expect(state.output(for: "ու") == "ՈՒ", "Uppercase digraph")
state.tapShift(at: 201)
expect(state.shift == .off, "One tap disables Caps Lock")
state.tapShift(at: 202)
state.tapShift(at: 203)
expect(state.shift == .off, "Slow taps do not enable Caps Lock")
state.selectPage(.numbers)
state.tapShift(at: 204)
expect(state.shift == .off && state.page == .numbers, "Shift does not affect the number page")
expect(KeyboardLayout.rows(for: .numbers)[0].prefix(10).joined() == "1234567890", "All digits")
expect(KeyboardLayout.rows(for: .symbols).flatMap { $0 }.contains("֏"), "Dram symbol")

// Armenian double-space punctuation: one tap stays a space; a quick second tap
// replaces exactly that space only after an Armenian letter in the same document.
let punctuationDocument = UUID()
let otherDocument = UUID()
var doubleSpace = ArmenianDoubleSpaceState()
expect(!doubleSpace.shouldReplaceSecondSpace(at: 10.0, documentIdentifier: punctuationDocument,
                                             contextBeforeInput: "Բարև"),
       "The first space after an Armenian word remains a normal space")
expect(doubleSpace.shouldReplaceSecondSpace(at: 10.2, documentIdentifier: punctuationDocument,
                                            contextBeforeInput: "Բարև "),
       "A quick second space replaces the first space with Armenian full stop")
expect(!doubleSpace.shouldReplaceSecondSpace(at: 11.0, documentIdentifier: punctuationDocument,
                                             contextBeforeInput: "Բարև"),
       "A slow first tap does not convert")
expect(!doubleSpace.shouldReplaceSecondSpace(at: 11.4, documentIdentifier: punctuationDocument,
                                             contextBeforeInput: "Բարև "),
       "A second tap outside the time window remains a space")
expect(!doubleSpace.shouldReplaceSecondSpace(at: 12.0, documentIdentifier: punctuationDocument,
                                             contextBeforeInput: "hello"),
       "Latin words do not receive Armenian punctuation")
expect(!doubleSpace.shouldReplaceSecondSpace(at: 12.1, documentIdentifier: punctuationDocument,
                                             contextBeforeInput: "hello "),
       "Latin double spaces remain untouched")
expect(!doubleSpace.shouldReplaceSecondSpace(at: 13.0, documentIdentifier: punctuationDocument,
                                             contextBeforeInput: "Բարև։"),
       "Punctuation is not treated as a letter")
expect(!doubleSpace.shouldReplaceSecondSpace(at: 13.1, documentIdentifier: punctuationDocument,
                                             contextBeforeInput: "Բարև։ "),
       "No duplicate full stop after Armenian punctuation")
expect(!doubleSpace.shouldReplaceSecondSpace(at: 14.0, documentIdentifier: punctuationDocument,
                                             contextBeforeInput: "Բարև"),
       "A candidate tap is scoped to its document")
expect(!doubleSpace.shouldReplaceSecondSpace(at: 14.1, documentIdentifier: otherDocument,
                                             contextBeforeInput: "Բարև "),
       "Switching documents cannot complete the previous pair")
expect(!doubleSpace.shouldReplaceSecondSpace(at: 15.0, documentIdentifier: punctuationDocument,
                                             contextBeforeInput: "և"),
       "The Armenian ligature can arm a pair")
expect(doubleSpace.shouldReplaceSecondSpace(at: 15.1, documentIdentifier: punctuationDocument,
                                            contextBeforeInput: "և "),
       "The Armenian ligature is accepted as a letter")
expect(!doubleSpace.shouldReplaceSecondSpace(at: 16.0, documentIdentifier: punctuationDocument,
                                             contextBeforeInput: "Բարև"),
       "Multiple trailing spaces are not converted")
expect(!doubleSpace.shouldReplaceSecondSpace(at: 16.1, documentIdentifier: punctuationDocument,
                                             contextBeforeInput: "Բարև  "),
       "Existing repeated spaces are preserved")

expect(WordSuggestions.currentPrefix(in: nil).isEmpty, "No document context is valid")
expect(WordSuggestions.currentPrefix(in: "բարև, շնոր") == "շնոր", "Prefix starts after punctuation")
expect(WordSuggestions.currentPrefix(in: "բարև ").isEmpty, "A space ends a prefix")
expect(WordSuggestions.matches(in: "շ").isEmpty, "No suggestions for one letter")
expect(WordSuggestions.matches(in: "շնոր").contains("շնորհակալություն"), "Bundled Armenian suggestion")
expect(WordSuggestions.matches(in: "Շնոր").contains("Շնորհակալություն"), "Title case completion")
expect(WordSuggestions.matches(in: "ՇՆՈՐ").contains("ՇՆՈՐՀԱԿԱԼՈՒԹՅՈՒՆ"), "Uppercase completion")
expect(WordSuggestions.matches(in: "շնոր", limit: 2).count == 2, "Suggestion limit")
expect(WordSuggestions.suffix(for: "շնորհակալություն", context: "շնոր") == "հակալություն ", "Append only the missing suffix")
expect(WordSuggestions.suffix(for: "շնորհակալություն", context: "բար") == nil, "Reject a stale suggestion after the cursor moves")
expect(WordSuggestions.suffix(for: "բարև", context: "բարև") == " ", "An exact match adds a space")
expect(KeyboardLayout.letterRows[0][6] == "և", "և replaces the first-row hyphen")
expect(KeyboardLayout.rows(for: .numbers).flatMap { $0 }.contains("-"), "Hyphen still available on numbers page")
// An explicit top gutter prevents the first row from entering the rounded cap.
for (width, landscape) in [(320.0, false), (402.0, false), (720.0, true)] {
    let layout = KeyboardGeometry(width: width, landscape: landscape)
    expect(layout.topInset >= 8, "Top row has breathing room in each orientation")
    expect(layout.bottomInset == 0, "Extension does not add an extra bottom footer")
    let keyArea = layout.preferredHeight - layout.topInset - layout.bottomInset
    expect(keyArea == 5 * layout.keyHeight + 4 * layout.rowGap, "Vertical budget fits all five rows without stretching")
}

var history = ClipboardHistory()
for number in 0..<105 { history.add("value \(number)") }
expect(history.entries.count == 100, "History is bounded to 100 texts")
expect(history.entries.first?.text == "value 104" && history.entries.last?.text == "value 5", "Newest first, oldest entries removed")
history.add("value 10")
expect(history.entries.first?.text == "value 10" && history.entries.count == 100, "Duplicate moves to front without growing history")
let exactText = "  Բարև և 👨‍👩‍👧‍👦\nsecond line  "
history.add(exactText)
expect(history.entries.first?.text == exactText, "History preserves spaces, newlines and Unicode")
history.add("  \n")
expect(history.entries.first?.text == exactText, "Empty clipboard text is ignored")
let encoded = try JSONEncoder().encode(history)
let decoded = try JSONDecoder().decode(ClipboardHistory.self, from: encoded)
expect(decoded.entries == history.entries, "History survives a persistence round trip")
let removed = history.entries[0].id
history.remove(id: removed)
expect(history.entries.count == 99 && !history.entries.contains(where: { $0.id == removed }), "Delete one entry")
history.clear()
expect(history.entries.isEmpty, "Clear all entries")

// Pinned clipboard snippets stay at the top and survive the 100-entry eviction limit.
var pinnedHistory = ClipboardHistory()
for number in 0..<ClipboardHistory.pinnedLimit {
    pinnedHistory.add("pinned \(number)", date: Date(timeIntervalSince1970: Double(number)))
    let id = pinnedHistory.entries.first(where: { $0.text == "pinned \(number)" })!.id
    expect(pinnedHistory.setPinned(true, id: id), "Pinning within the limit succeeds")
}
expect(pinnedHistory.pinnedCount == ClipboardHistory.pinnedLimit, "Pinned entries are counted")
let firstPinnedID = pinnedHistory.entries.first(where: { $0.text == "pinned 0" })?.id
pinnedHistory.add("pinned 0", date: Date(timeIntervalSince1970: 500))
expect(pinnedHistory.entries.first?.id == firstPinnedID, "Re-adding a pinned duplicate preserves its stable ID")
expect(pinnedHistory.entries.first?.isPinned == true, "Re-adding a pinned duplicate preserves its pin")
let countBeforeUnknownPin = pinnedHistory.pinnedCount
expect(pinnedHistory.setPinned(true, id: UUID()), "Unknown IDs are ignored safely")
expect(pinnedHistory.pinnedCount == countBeforeUnknownPin, "Unknown IDs do not change the pin count")
pinnedHistory.add("overflow candidate")
let overflowID = pinnedHistory.entries.first(where: { $0.text == "overflow candidate" })!.id
expect(!pinnedHistory.setPinned(true, id: overflowID), "The eleventh pinned entry is rejected")
expect(!pinnedHistory.entries.first(where: { $0.id == overflowID })!.isPinned, "Rejected pinning leaves the entry unchanged")
for number in 0..<105 { pinnedHistory.add("ordinary \(number)") }
expect(pinnedHistory.entries.count == ClipboardHistory.limit, "Pinned history remains within the 100-entry total limit")
expect(pinnedHistory.pinnedCount == ClipboardHistory.pinnedLimit, "All pinned entries survive eviction")
expect(pinnedHistory.entries.prefix(ClipboardHistory.pinnedLimit).allSatisfy(\.isPinned), "Pinned entries stay grouped at the top")
expect(pinnedHistory.entries.last?.text == "ordinary 15", "Oldest unpinned entries are evicted first")
let unpinID = pinnedHistory.entries[0].id
expect(pinnedHistory.setPinned(false, id: unpinID), "Unpinning succeeds")
expect(pinnedHistory.pinnedCount == ClipboardHistory.pinnedLimit - 1, "Unpinning frees one pin slot")
expect(pinnedHistory.entries.first?.isPinned == true, "Other pinned entries remain above unpinned entries")
let newlyPinnedID = pinnedHistory.entries.first(where: { $0.text == "ordinary 104" })!.id
expect(pinnedHistory.setPinned(true, id: newlyPinnedID), "A freed pin slot can be reused")
expect(pinnedHistory.entries.first?.id == newlyPinnedID, "A newly pinned entry moves to the top")

let legacyEntryJSON = #"{"id":"00000000-0000-0000-0000-000000000001","text":"legacy","date":0}"#
let legacyEntry = try JSONDecoder().decode(ClipboardEntry.self, from: Data(legacyEntryJSON.utf8))
expect(!legacyEntry.isPinned, "Legacy clipboard entries without isPinned decode as unpinned")
let legacyHistoryJSON = #"{"entries":[{"id":"00000000-0000-0000-0000-000000000001","text":"older","date":0},{"id":"00000000-0000-0000-0000-000000000002","text":"newer","date":1}]}"#
let legacyHistory = try JSONDecoder().decode(ClipboardHistory.self, from: Data(legacyHistoryJSON.utf8))
expect(legacyHistory.entries.count == 2 && legacyHistory.pinnedCount == 0, "The previous history-file format remains readable")
var historyToNormalize = ClipboardHistory()
historyToNormalize.add("ordinary")
historyToNormalize.add("keep pinned")
let itemToPin = historyToNormalize.entries.first(where: { $0.text == "keep pinned" })!.id
expect(historyToNormalize.setPinned(true, id: itemToPin), "A migration fixture can be pinned")
let normalizedHistory = ClipboardHistory.normalized(from: historyToNormalize)
expect(normalizedHistory.entries.first?.text == "keep pinned" && normalizedHistory.entries.first?.isPinned == true,
       "History normalization preserves pinned status and grouping")
let pinnedRoundTrip = try JSONDecoder().decode(ClipboardHistory.self, from: JSONEncoder().encode(pinnedHistory))
expect(pinnedRoundTrip.entries == pinnedHistory.entries, "Pin state survives persistence round-trip")
expect(KeyboardSettings.soundEnabled(stored: nil), "Clicks are enabled on a fresh keyboard installation")
expect(!KeyboardSettings.soundEnabled(stored: false), "Explicit mute persists")
expect(KeyboardSettings.soundEnabled(stored: true), "Sound can be enabled again")
var renderCache = KeyboardRenderCache()
let baseline = KeyboardRenderSnapshot(page: .letters, shift: .off, theme: .dark)
let initialRender = renderCache.update(baseline)
expect(initialRender.labels && initialRender.colors && initialRender.shift, "Initial keyboard draws all artwork")
var redundantArtworkUpdates = 0
for _ in 0..<1000 {
    let changes = renderCache.update(baseline)
    if changes.labels || changes.colors || changes.shift { redundantArtworkUpdates += 1 }
}
expect(redundantArtworkUpdates == 0, "1000 unchanged text callbacks require zero key-artwork passes")
let shiftChange = renderCache.update(KeyboardRenderSnapshot(page: .letters, shift: .once, theme: .dark))
expect(shiftChange.labels && shiftChange.shift && !shiftChange.colors, "Shift updates labels and icon without recoloring all keys")
let consumedShift = renderCache.update(baseline)
expect(consumedShift.labels && consumedShift.shift, "One-shot Shift consumption returns labels to lowercase")
let lightChange = renderCache.update(KeyboardRenderSnapshot(page: .letters, shift: .off, theme: .light))
expect(lightChange.colors && !lightChange.labels && !lightChange.shift, "Theme transition recolors without replacing labels or Shift image")
renderCache.reset()
let rebuilt = renderCache.update(baseline)
expect(rebuilt.labels && rebuilt.colors && rebuilt.shift, "Rebuilt keys receive complete artwork")
// Regression: lifting the finger, then pressing again, cannot revive an old hold.
var deleteRepeat = BackspaceRepeatState()
expect(!deleteRepeat.isActive(session: 0), "Deletion is idle before the first touch")
let firstHold = deleteRepeat.begin()
for _ in 1..<BackspaceRepeatState.repeatsBeforeAcceleration {
    expect(deleteRepeat.delayAfterRepeat(session: firstHold) == BackspaceRepeatState.normalInterval,
           "The first repeat phase stays precise")
}
expect(deleteRepeat.delayAfterRepeat(session: firstHold) == BackspaceRepeatState.acceleratedInterval,
       "A sustained hold switches to the faster phase")
for _ in 0..<1000 {
    expect(deleteRepeat.delayAfterRepeat(session: firstHold) == BackspaceRepeatState.acceleratedInterval,
           "Long holds stay capped at the same maximum rate")
}
deleteRepeat.cancel()
expect(!deleteRepeat.isActive(session: firstHold), "Release immediately disables the hold")
expect(deleteRepeat.delayAfterRepeat(session: firstHold) == nil, "A cancelled callback cannot schedule another deletion")
let secondHold = deleteRepeat.begin()
expect(secondHold != firstHold, "Every hold receives a new session")
expect(deleteRepeat.delayAfterRepeat(session: firstHold) == nil, "A stale callback cannot affect a new hold")
expect(deleteRepeat.delayAfterRepeat(session: secondHold) == BackspaceRepeatState.normalInterval,
       "A new press starts at the precise rate, not the previous accelerated rate")
deleteRepeat.cancel()
deleteRepeat.cancel()
expect(!deleteRepeat.isActive(session: secondHold), "Cancellation is safe to repeat")

// This model checks scheduled cadence, not real iPhone latency or timer accuracy.
var cadence = BackspaceRepeatState()
let cadenceHold = cadence.begin()
var scheduledTime = BackspaceRepeatState.initialDelay
for deletion in 2...100 {
    guard let next = cadence.delayAfterRepeat(session: cadenceHold) else {
        fatalError("Active cadence unexpectedly stopped")
    }
    if deletion < 100 { scheduledTime += next }
}
expect(scheduledTime < 5, "The planned cadence removes 100 characters in under 5 seconds")
expect(LetterSize.resolve(nil) == .medium, "Default letter size is medium")
expect(LetterSize.resolve("invalid") == .medium, "Invalid size falls back to medium")
for size in LetterSize.allCases {
    expect(LetterSize.resolve(size.rawValue) == size, "Size persistence round trip")
}
for narrow in [false, true] {
    for landscape in [false, true] {
        expect(LetterSize.small.points(narrow: narrow, landscape: landscape) < LetterSize.medium.points(narrow: narrow, landscape: landscape), "Small is smaller than medium")
        expect(LetterSize.medium.points(narrow: narrow, landscape: landscape) < LetterSize.large.points(narrow: narrow, landscape: landscape), "Medium is smaller than large")
    }
}
expect(LetterSize.small.points(narrow: false, landscape: false) == 22, "Small portrait size")
expect(LetterSize.medium.points(narrow: false, landscape: false) == 26, "Medium portrait size")
expect(LetterSize.large.points(narrow: false, landscape: false) == 28, "Large portrait size")
let preferences = UserDefaults(suiteName: "haykeys.tests.\(UUID().uuidString)")!
for size in LetterSize.allCases {
    preferences.set(size.rawValue, forKey: LetterSize.storageKey)
    expect(LetterSize.resolve(preferences.string(forKey: LetterSize.storageKey)) == size, "Stored size is restored")
}
expect(Set(LetterSize.allCases.map(\.shortTitle)).count == 3, "Distinct settings labels")
var lazySpace = ArmenianDoubleSpaceState()
var contextReads = 0
func countedContext() -> String? { contextReads += 1; return "բարեւ " }
let lazyDocument = UUID()
expect(!lazySpace.shouldReplaceSecondSpace(at: 100, documentIdentifier: lazyDocument, contextBeforeInput: countedContext()), "First space never fetches context")
expect(contextReads == 0, "No first-space context lookup")
expect(lazySpace.shouldReplaceSecondSpace(at: 100.2, documentIdentifier: lazyDocument, contextBeforeInput: countedContext()), "Second space still substitutes punctuation")
expect(contextReads == 1, "Second space fetches context exactly once")
expect(!lazySpace.shouldReplaceSecondSpace(at: 101, documentIdentifier: lazyDocument, contextBeforeInput: countedContext()), "New first space")
expect(!lazySpace.shouldReplaceSecondSpace(at: 101.2, documentIdentifier: UUID(), contextBeforeInput: countedContext()), "Different document does not substitute")
expect(contextReads == 1, "Different document skips context lookup")
expect(ClipboardPreview.title(for: "https://example.com/path?q=1") == "example.com", "URL preview uses domain")
expect(ClipboardPreview.title(for: "  բարեւ\nաշխարհ  ") == "բարեւ աշխարհ", "Text preview is one line")
expect(ClipboardPreview.title(for: " ") == nil, "Empty clipboard hidden")
expect(ClipboardPreview.title(for: String(repeating: "ա", count: 200))?.count == 100, "Preview bounded")
expect(ClipboardOffer(value: nil, changeCount: 3) == nil, "Denied or unavailable clipboard never creates an offer")
expect(ClipboardOffer(value: "", changeCount: 3) == nil, "Empty clipboard never creates an offer")
expect(ClipboardOffer(value: " \n\t", changeCount: 3) == nil, "Whitespace-only clipboard never creates an offer")
let clipboardOriginal = "  Բարև աշխարհ\nEna cuic tvi  "
let clipboardOffer = ClipboardOffer(value: clipboardOriginal, changeCount: 12)
expect(clipboardOffer?.title == "Բարև աշխարհ Ena cuic tvi", "Preview contains copied multilingual text")
expect(clipboardOffer?.insertionText(currentChange: 12) == clipboardOriginal, "Insert original including spaces and line breaks")
expect(clipboardOffer?.insertionText(currentChange: 13) == nil, "Never paste a different clipboard revision")
let linkOffer = ClipboardOffer(value: "https://example.com/path?q=1", changeCount: 14)
expect(linkOffer?.title == "example.com", "URL preview is the domain")
expect(linkOffer?.insertionText(currentChange: 14) == "https://example.com/path?q=1", "URL insertion preserves the full link")

// Clipboard reads are revision-scoped.
var previewSession = ClipboardPreviewSession()
expect(previewSession.observe(1), "New clipboard revision observed")
expect(previewSession.needsRead, "New revision allows a read")
expect(previewSession.beginRead(1), "First clipboard read allowed")
previewSession.completeRead(clipboardOriginal, requested: 1, current: 1)
expect(previewSession.offer?.insertionText(currentChange: 1) == clipboardOriginal, "Preview session preserves exact original")
expect(!previewSession.beginRead(1), "Duplicate content read prevented")
expect(!previewSession.observe(1), "Repeated metadata observation is a no-op")
previewSession.consume(1)
expect(previewSession.offer == nil && !previewSession.needsRead, "Consumed preview does not reappear on a poll")
expect(previewSession.observe(2) && previewSession.offer == nil, "New copy invalidates old preview")
expect(previewSession.beginRead(2), "New copy read allowed")
previewSession.completeRead(nil, requested: 2, current: 2)
expect(previewSession.offer == nil && !previewSession.beginRead(2), "Denied read hides panel without repeated prompts")
previewSession.reset()
expect(previewSession.beginRead(2), "New keyboard session can try again")
previewSession.completeRead("old", requested: 2, current: 3)
expect(previewSession.offer == nil && previewSession.revision == 3 && previewSession.needsRead, "Copy racing a read invalidates result and allows fresh read")
expect(previewSession.beginRead(3), "Racing copy can be retrieved")
previewSession.completeRead("new", requested: 3, current: 3)
expect(previewSession.offer?.text == "new", "New content replaces prior preview")

expect(WordSuggestions.candidates(prefix: "մայր", completion: true, spelling: true).contains("մայր"), "Exact word suggestion")
expect(WordSuggestions.candidates(prefix: "մայր", completion: true, spelling: true).count == 3, "Three suggestions")
expect(WordSuggestions.candidates(prefix: "մայր", completion: false, spelling: false).isEmpty, "Both options disabled")
expect(WordSuggestions.candidates(prefix: "բարեվ", completion: false, spelling: true).contains("բարև") == false, "No unsafe multi-character replacement")
expect(WordSuggestions.oneEdit("մայր", "մյար"), "Transposed letters")
expect(WordSuggestions.candidates(prefix: "մյար", completion: false, spelling: true).contains("մայր"), "Spelling candidate")
expect(WordSuggestions.candidates(prefix: "hello", completion: true, spelling: true).isEmpty, "Non-Armenian ignored")
expect(KeyboardSettings.languageFeatureEnabled(stored: nil), "Language features default on")
expect(!KeyboardSettings.languageFeatureEnabled(stored: false), "Language features can be disabled")
expect(WordSuggestions.automaticCorrection(for: "մյար") == "մայր", "Unique transposition corrected")
expect(WordSuggestions.automaticCorrection(for: "մայր") == nil, "Known word unchanged")
expect(WordSuggestions.automaticCorrection(for: "բար") == nil, "Incomplete word unchanged")
expect(WordSuggestions.automaticCorrection(for: "hello") == nil, "Foreign words unchanged")
expect(WordSuggestions.candidates(prefix: "մ", completion: true, spelling: true).count == 3, "Suggestions from first letter")
expect(WordSuggestions.candidates(prefix: "ժժժժ", completion: true, spelling: false) == ["ժժժժ"], "Unknown text preserved")
expect(WordSuggestions.vocabularyCount >= 150, "Offline fallback vocabulary exists")
expect(WordSuggestions.candidates(prefix: "մյար", completion: true, spelling: true).contains("մայր"), "Combined mode proposes a typo correction")
expect(!WordSuggestions.candidates(prefix: "մյար", completion: true, spelling: false).contains("մայր"), "Spelling toggle disables typo candidates")
expect(WordSuggestions.automaticCorrection(for: "մայյր") == "մայր", "Repeated character corrected")
expect(WordSuggestions.automaticCorrection(for: "Մյար") == "Մայր", "Capitalization preserved")
expect(WordSuggestions.automaticCorrection(for: "ՄՅԱՐ") == "ՄԱՅՐ", "Caps lock correction preserved")
let prefsDomain = "HayKeys.CoreTests." + UUID().uuidString
let prefsStore = UserDefaults(suiteName: prefsDomain)!
defer { prefsStore.removePersistentDomain(forName: prefsDomain) }
let defaultPrefs = KeyboardPreferences.load(from: prefsStore, shared: nil)
expect(defaultPrefs.completion && defaultPrefs.spelling && defaultPrefs.autocorrection && defaultPrefs.sound && !defaultPrefs.clipboard && defaultPrefs.learning == false, "Core features default on; optional private features opt in")
expect(defaultPrefs.size == "medium", "Medium default")
var changedPrefs = defaultPrefs
changedPrefs.learning = false
changedPrefs.autocorrection = false
changedPrefs.completion = false
changedPrefs.size = "large"
changedPrefs.save(to: prefsStore)
expect(KeyboardPreferences.load(from: prefsStore, shared: nil) == changedPrefs, "Persistent independent toggles")
let legacyDomain = "HayKeys.LegacyTests." + UUID().uuidString
let legacyStore = UserDefaults(suiteName: legacyDomain)!
defer { legacyStore.removePersistentDomain(forName: legacyDomain) }
legacyStore.set(true, forKey: KeyboardSettings.completionKey)
legacyStore.set("small", forKey: LetterSize.storageKey)
expect(KeyboardPreferences.load(from: prefsStore, shared: legacyStore) == changedPrefs, "Local keyboard settings override legacy shared values")
changedPrefs.save(to: prefsStore)
expect(legacyStore.bool(forKey: KeyboardSettings.completionKey), "Local save leaves legacy shared store unchanged")
prefsStore.removeObject(forKey: LetterSize.storageKey)
expect(KeyboardPreferences.load(from: prefsStore, shared: legacyStore).size == "small", "Missing local value can migrate from legacy store")
changedPrefs.save(to: prefsStore)
expect(KeyboardPreferences.load(from: prefsStore, shared: nil).size == "large", "Local size survives without shared access")
let spaceLabelHint = "Надпись «Հայերեն» находится на пробеле, дополнительной нижней полосы нет."
let settingsHint = "Все настройки находятся на клавиатуре HayKeys. Выберите клавиатуру через 🌐 и нажмите ⚙ рядом с 123. Изменения сохраняются автоматически."
for language in ["hy", "en", "de"] {
    expect(HKText.t(settingsHint, preferred: [language]) != settingsHint, "Settings hint is localized")
    expect(HKText.t(spaceLabelHint, preferred: [language]) != spaceLabelHint, "Space label hint is localized")
}
expect(WordSuggestions.displayCandidates(prefix: "մյար", completion: false, spelling: false, correction: "մայր") == ["մյար", "մայր"], "Auto-correction visible even when completion disabled")
expect(WordSuggestions.displayCandidates(prefix: "մյար", completion: true, spelling: true, correction: "մայր").prefix(2) == ["մյար", "մայր"], "Literal and correction ordered")
var personal = PersonalVocabulary()
for _ in 0..<5 { personal.record("մայրիկ", after: "իմ") }
personal.record("մայրենի")
expect(personal.ranked(prefix: "մա", previous: "").first == "մայրիկ", "Frequent personal word ranked first")
for _ in 0..<10 { personal.record("մայրենի", after: "լեզու") }
expect(personal.ranked(prefix: "մա", previous: "իմ").first == "մայրիկ", "Context outranks global count")
expect(WordSuggestions.displayCandidates(prefix: "մա", completion: true, spelling: true, correction: nil, learned: personal, previous: "իմ").prefix(2) == ["մա", "մայրիկ"], "Personal candidates override corpus")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, previous: "բարի").first == "լույս", "Next word after space")
expect(WordSuggestions.previousWord(in: "իմ մա", prefix: "մա") == "իմ", "Previous word extracted")
expect(WordSuggestions.previousWord(in: "բարի ", prefix: "") == "բարի", "Previous word after space")
expect(WordSuggestions.previousWord(in: "բարի։ ", prefix: "") == "", "Do not cross sentence punctuation")
personal.record("մյար")
expect(WordSuggestions.automaticCorrection(for: "մյար", learned: personal) == nil, "Learned literal protected")
personal.record("hello")
expect(!personal.contains("hello"), "Non-Armenian words not learned")
personal.save(to: prefsStore)
expect(PersonalVocabulary.load(from: prefsStore).words == personal.words, "Personal word counts persist")
expect(PersonalVocabulary.load(from: prefsStore).pairs == personal.pairs, "Personal pair counts persist")
prefsStore.removeObject(forKey: PersonalVocabulary.storageKey)
expect(PersonalVocabulary.load(from: prefsStore).words.isEmpty, "Reset removes personal dictionary")
// Popularity is based on actual use, not on displaying a candidate.
var popularity = PersonalVocabulary()
for _ in 0..<9 { popularity.record("մայրիկ") }
expect(!popularity.isPopular("մայրիկ"), "Nine uses do not reach the popularity threshold")
popularity.record("մայրիկ")
expect(popularity.isPopular("մայրիկ"), "Tenth use promotes a word")
expect(popularity.isPreferred("մայրիկ", after: ""), "Popular word gets preference without context")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, learned: popularity).first == "մայրիկ", "Frequently used word first in empty field")
expect(WordSuggestions.displayCandidates(prefix: "մա", completion: true, spelling: true, correction: nil, learned: popularity).prefix(2) == ["մա", "մայրիկ"], "Literal preserved and popular completion promoted")
expect(KeyboardLayout.visibleRows(for: .numbers).map(\.count) == [10, 10, 5], "System-style numeric rows")
expect(KeyboardLayout.visibleRows(for: .symbols).map(\.count) == [10, 12, 10], "Three visible symbol rows")
let allSymbols = Set(KeyboardLayout.visibleRows(for: .symbols).flatMap { $0 } + KeyboardLayout.symbolAlternates.values.flatMap { $0 })
expect(["®", "™", "°", "§", "±", "×", "÷", "•", "№", "“", "”", "‘", "’", "֏"].allSatisfy { allSymbols.contains($0) }, "Secondary symbols remain available")
expect(KeyboardLayout.preferredHeight(for: .numbers, geometry: KeyboardGeometry(width: 402, landscape: false)) == 211, "Compact numeric page")
expect(KeyboardLayout.preferredHeight(for: .letters, geometry: KeyboardGeometry(width: 402, landscape: false)) == 213, "Compact five-row letter height")
expect(KeyboardPreferences.load(from: prefsStore, shared: nil).learning == false, "Learning toggle persists in preferences")
// Context takes precedence over the global popularity boost.
var greetings = PersonalVocabulary()
for _ in 0..<100 { greetings.record("բարև") }
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, learned: greetings).first == "բարև", "Frequent greeting at sentence start")
let afterGreeting = WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, learned: greetings, recent: ["բարև"])
expect(afterGreeting.first == "բոլորին" && !afterGreeting.contains("բարև"), "Never immediately repeat popular greeting")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, learned: greetings, recent: ["բարի"]).first == "լույս", "Context beats unrelated popular words")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, learned: greetings, recent: ["ես", "ուզում"]).first == "եմ", "Two-word context predicts correct verb agreement")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, learned: greetings, recent: ["դու", "ուզում"]).first == "ես", "Different subject changes continuation")
expect(WordSuggestions.recentWords(in: "Ես  ուզում ", prefix: "") == ["ես", "ուզում"], "Multiple spaces preserve context")
expect(WordSuggestions.recentWords(in: "Բարև։ Ես ուզում ", prefix: "") == ["ես", "ուզում"], "Context does not cross sentences")
expect(WordSuggestions.recentWords(in: "Ես ուզում\n", prefix: "").isEmpty, "Context does not cross lines")
expect(WordSuggestions.recentWords(in: "Ես ուզում գ", prefix: "գ") == ["ես", "ուզում"], "Partial word excluded from context")
for _ in 0..<10 { greetings.record("խոսել", after: "եմ", recent: ["ուզում", "եմ"]) }
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, learned: greetings, recent: ["ուզում", "եմ"]).first == "խոսել", "Learned three-word sequence wins")
expect(greetings.triples?["ուզում եմ խոսել"] == 10, "Triple uses counted exactly")
greetings.save(to: prefsStore)
expect(PersonalVocabulary.load(from: prefsStore).triples == greetings.triples, "Triples survive restart")
let oldVocabulary = Data(#"{"words":{"բարև":10},"pairs":{}}"#.utf8)
expect((try? JSONDecoder().decode(PersonalVocabulary.self, from: oldVocabulary))?.isPopular("բարև") == true, "Old learned vocabulary migrates without data loss")
expect(WordSuggestions.displayCandidates(prefix: "բար", completion: true, spelling: true, correction: nil, learned: greetings, recent: ["բարև"]).contains("բարև"), "Explicit prefix can still repeat a word")
expect(!WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, learned: greetings, recent: ["հեռախոսահամար"]).contains("բարև"), "No unrelated greeting in unknown context")
for _ in 0..<10 { greetings.record("բարև", after: "բոլորին", recent: ["բարև", "բոլորին"]) }
expect(!WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, learned: greetings, recent: ["բարև", "բոլորին"]).contains("բարև"), "Learned loop does not repeat recent words")
expect(WordSuggestions.vocabularyCount >= 400, "Expanded offline fallback dictionary")
expect(HKText.language(for: ["hy-AM", "ru-RU"]) == "hy", "Armenian device localization")
expect(HKText.language(for: ["de-DE"]) == "de", "German device localization")
expect(HKText.language(for: ["fr-FR"]) == "en", "Unsupported language falls back to English")
expect(HKText.language(for: ["fr-FR", "ru-RU"]) == "ru", "Preferred supported language selected")
expect(HKText.t("Готово", preferred: ["en-US"]) == "Done", "English settings label")
expect(HKText.t("Готово", preferred: ["ru-RU"]) == "Готово", "Russian settings label")
expect(HKText.t("Готово", preferred: ["hy-AM"]) == "Պատրաստ է", "Armenian settings label")
expect(WordSuggestions.conversationExampleCount >= 200, "Expanded authored conversation examples")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, recent: ["կես", "ժամից"]).first == "կհասնեմ", "Everyday phrase prediction")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, recent: ["մեկ", "բաժակ"]).contains("սուրճ"), "Food and drink phrase prediction")
// 1.4.24: unified top budget and four-word contextual prediction.
for g in [KeyboardGeometry(width: 320, landscape: false), KeyboardGeometry(width: 402, landscape: false), KeyboardGeometry(width: 874, landscape: true)] {
    expect(g.contentTop(hasAccessory: true) == 38, "Accessory plus two-point gap, no double gutter")
    expect(g.contentTop(hasAccessory: false) <= 10, "No reserved empty accessory")
    expect(g.contentHeight(hasAccessory: true) - g.contentTop(hasAccessory: true) == g.contentHeight(hasAccessory: false) - g.contentTop(hasAccessory: false), "Key row height preserved")
    expect(g.contentTop(hasAccessory: false, compactSearch: true) == (g.landscape ? 8 : 24), "Compact search gutter")
}
expect(WordSuggestions.rankContext(curated: ["օր", "լույս"], corpus: ["օր": 1, "լույս": 80], personal: [:]).first == "լույս", "Actual corpus counts influence ranking")
expect(WordSuggestions.rankContext(curated: ["օր"], corpus: ["օր": 15], personal: ["լույս": 100]).first == "լույս", "Repeated local context can outrank corpus")
var longer = PersonalVocabulary()
for _ in 0..<10 { longer.record("զանգիր", recent: ["երբ", "տուն", "հասնես"]) }
for _ in 0..<30 { longer.record("գրիր", recent: ["եթե", "տուն", "հասնես"]) }
expect(longer.quadruples?["երբ տուն հասնես զանգիր"] == 10, "Four-word count")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, learned: longer, recent: ["երբ", "տուն", "հասնես"]).first == "զանգիր", "Longest context wins over frequent different phrase")
expect(WordSuggestions.displayCandidates(prefix: "գ", completion: true, spelling: true, correction: nil, learned: longer, recent: ["երբ", "տուն", "հասնես"]).contains("գրիր"), "Explicit prefix backs off to matching alternatives")
longer.save(to: prefsStore)
expect(PersonalVocabulary.load(from: prefsStore).quadruples == longer.quadruples, "Four-word counts persist")
expect(WordSuggestions.vocabularyCount >= 1000, "Expanded offline vocabulary")
expect(WordSuggestions.conversationExampleCount >= 400, "Expanded conversational examples")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, recent: ["սուրճը", "առանց", "շաքարի"]).first == "խնդրում", "New four-word conversation example")
expect(WordSuggestions.vocabularyCount >= 1200, "Larger offline vocabulary")
expect(WordSuggestions.conversationExampleCount >= 550, "Larger offline phrase corpus")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, recent: ["մարտկոցի", "լիցքը"]).contains("բավականաչափ"), "New contextual phrase")
expect(!WordSuggestions.rankContext(curated: ["օր"], corpus: [:], personal: [:], usage: ["բարև": 1000]).contains("բարև"), "Global popularity cannot inject unrelated words")
expect(WordSuggestions.rankContext(curated: [], corpus: ["օր": 2, "լույս": 2], personal: [:], usage: ["լույս": 10]).first == "լույս", "Personal usage breaks contextual ties")
expect(KeyboardGeometry(width: 402, landscape: false).contentHeight(hasAccessory: true) == 237, "Five rows and two-line accessory fit compact height")
expect(KeyboardGeometry(width: 402, landscape: false).contentHeight(hasAccessory: false) == 209, "Empty accessory does not reserve space")
expect(HKText.t("Как работает HayKeys", preferred: ["en-US"]) == "How HayKeys works", "English explanation localized")
expect(HKText.t("Как работает HayKeys", preferred: ["hy-AM"]) != "Как работает HayKeys", "Armenian explanation localized")
expect(HKText.t("Как работает HayKeys", preferred: ["de-DE"]) == "So funktioniert HayKeys", "German explanation localized")
// Regression coverage for the complete candidate pool and context-dependent learning.
expect(WordSuggestions.vocabularyCount >= 1700, "Expanded built-in Armenian vocabulary")
expect(WordSuggestions.conversationExampleCount >= 720, "Expanded built-in conversational phrases")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, recent: ["վճարման", "անդորրագիրը"]).contains("պահիր"), "New shopping phrase")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, recent: ["մեքենայի", "անվադողը"]).contains("ծակվել"), "New transport phrase")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, recent: ["գիտական", "հոդվածի"]).contains("հղումը"), "New education phrase")
var usage26 = PersonalVocabulary()
for _ in 0..<12 { usage26.record("գիտեմ", recent: ["ես"]) }
for _ in 0..<20 { usage26.record("գալ", recent: ["դու", "կարող", "ես"]) }
expect(WordSuggestions.displayCandidates(prefix: "գ", completion: true, spelling: true, correction: nil, learned: usage26, recent: ["ես"]).dropFirst().first == "գիտեմ", "Personal prefix and context")
expect(WordSuggestions.displayCandidates(prefix: "գ", completion: true, spelling: true, correction: nil, learned: usage26, recent: ["դու", "կարող", "ես"]).dropFirst().first == "գալ", "Same prefix, different ordered context")
let upper26 = WordSuggestions.displayCandidates(prefix: "Գ", completion: true, spelling: true, correction: nil, learned: usage26, recent: ["ես"])
expect(upper26.prefix(2) == ["Գ", "ԳԻՏԵՄ"], "Case preserved in contextual completion")
expect(Set(upper26.map { $0.lowercased() }).count == upper26.count && upper26.count <= 3, "Only distinct visible suggestions")
let long26 = "հանրապետության"
usage26.record(long26, recent: ["հայաստանի"])
expect(WordSuggestions.displayCandidates(prefix: "հանր", completion: true, spelling: true, correction: nil, learned: usage26, recent: ["հայաստանի"]).contains(long26), "Long candidates retain original untruncated string")
expect(WordSuggestions.suffix(for: long26, context: "հանր") == "ապետության ", "Full suffix inserted, not abbreviated label")
expect(!WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, learned: usage26, recent: ["գիտեմ"]).contains("գիտեմ"), "No immediate repetition")
// 1.4.28: explicit Armenian spelling, learning and independent feature switches.
expect(WordSuggestions.automaticCorrection(for: "աղչիկ") == "աղջիկ", "Common Armenian misspelling corrected")
expect(WordSuggestions.automaticCorrection(for: "Աղչիկ") == "Աղջիկ", "Title case spelling")
expect(WordSuggestions.automaticCorrection(for: "ԱՂՉԻԿ") == "ԱՂՋԻԿ", "Uppercase spelling")
expect(WordSuggestions.automaticCorrection(for: "աղչիկների") == "աղջիկների", "Inflected misspelling corrected")
expect(WordSuggestions.automaticCorrection(for: "աղջիկ") == nil, "Correct spelling stays untouched")
expect(WordSuggestions.automaticCorrection(for: "աղջկա") == nil, "Correct genitive stays untouched")
expect(WordSuggestions.displayCandidates(prefix: "աղչիկ", completion: true, spelling: true, correction: nil).prefix(2) == ["աղչիկ", "աղջիկ"], "Spelling correction visible without autocorrection")
expect(WordSuggestions.displayCandidates(prefix: "աղչիկ", completion: false, spelling: true, correction: nil).contains("աղջիկ"), "Spelling works without completion")
expect(!WordSuggestions.displayCandidates(prefix: "աղչիկ", completion: true, spelling: false, correction: nil).contains("աղջիկ"), "Spelling disabled does not force replacement")
expect(WordSuggestions.displayCandidates(prefix: "աղչիկ", completion: false, spelling: false, correction: "աղջիկ").contains("աղջիկ"), "Autocorrection independent from other features")
var stale28 = PersonalVocabulary()
for _ in 0..<15 { stale28.record("աղչիկ") }
expect(WordSuggestions.automaticCorrection(for: "աղչիկ", learned: stale28) == "աղջիկ", "Previously learned typo cannot block reviewed spelling")
expect(!WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, learned: stale28).contains("աղչիկ"), "Old known typo is not a next-word prediction")
expect(!WordSuggestions.learnableWord("աղչիկ"), "Do not automatically memorize reviewed typo")
expect(WordSuggestions.learnableWord("աղջիկ"), "Learn correct form")
expect(WordSuggestions.learnableWord("աղչիկ", explicit: true), "Explicit literal choice remains possible")
expect(WordSuggestions.displayCandidates(prefix: "աղջ", completion: true, spelling: true, correction: nil).contains("աղջիկ"), "Correct completion available")
expect(WordSuggestions.displayCandidates(prefix: "", completion: true, spelling: true, correction: nil, recent: ["աղջկա", "անունը"]).contains("գիտես"), "New phrase continuation")
expect(WordSuggestions.vocabularyCount >= 2300, "Expanded built-in dictionary")
expect(WordSuggestions.conversationExampleCount >= 790, "Expanded phrase base")
expect(HKText.t("Для оценки обучения рекомендуем 10 дней использования. Отключить его можно в любой момент.", preferred: ["en-US"]) != "Для оценки обучения рекомендуем 10 дней использования. Отключить его можно в любой момент.", "Learning recommendation localized")
// 1.4.29 semantic spelling presentation.
let marked29 = WordSuggestions.presentation(prefix: "բարցրանալ", completion: true, spelling: true, autocorrection: true)
expect(marked29.first?.role == .literalMisspelling && marked29.first?.title == "«բարցրանալ»", "Original typo visibly distinguished")
expect(marked29.dropFirst().first == .init(word: "բարձրանալ", role: .correction), "Correct form has correction role")
let pasted29 = WordSuggestions.currentPrefix(in: "աղջիկներով բարցրանալ")
expect(WordSuggestions.presentation(prefix: pasted29, completion: true, spelling: true, autocorrection: false) == marked29, "Pasted word gets same spelling analysis")
expect(WordSuggestions.presentation(prefix: "բարձրանալ", completion: true, spelling: true, autocorrection: true).allSatisfy { $0.role == .ordinary }, "Valid word not marked")
expect(WordSuggestions.presentation(prefix: "բարցրանալ", completion: true, spelling: false, autocorrection: false).allSatisfy { $0.role == .ordinary }, "Correction disabled")
expect(WordSuggestions.presentation(prefix: "աղջ", completion: true, spelling: true, autocorrection: true).allSatisfy { $0.role == .ordinary }, "Valid unfinished prefix")
expect(WordSuggestions.presentation(prefix: "աղչիկ", completion: false, spelling: true, autocorrection: false).dropFirst().first?.word == "աղջիկ", "Spelling only")
expect(WordSuggestions.presentation(prefix: "բարցրանալ", completion: false, spelling: false, autocorrection: true).first?.role == .literalMisspelling, "Autocorrection only")
expect(WordSuggestions.presentation(prefix: "hello", completion: true, spelling: true, autocorrection: true).isEmpty, "Non-Armenian text")
expect(WordSuggestions.presentation(prefix: "", completion: true, spelling: true, autocorrection: true).allSatisfy { $0.role == .ordinary }, "Next-word predictions not marked")
expect(WordSuggestions.automaticCorrection(for: "բարցրանում") == "բարձրանում", "Inflected example")
expect(HKText.t("Исправить слово", preferred: ["hy-AM"]) == "Ուղղել բառը", "Correction accessibility localized")
let uncertain29 = WordSuggestions.presentation(prefix: "նկերներ", completion: true, spelling: true, autocorrection: true)
expect(uncertain29.first?.role == .possibleMisspelling && uncertain29.dropFirst().first?.role == .possibleCorrection, "Ambiguous typo has distinct manual-only role")
expect(WordSuggestions.automaticCorrection(for: "նկերներ") == nil, "Ambiguous manual candidate cannot trigger automatic replacement")
var learned29 = PersonalVocabulary()
for _ in 0..<10 { learned29.record("բարցրանալ") }
expect(WordSuggestions.presentation(prefix: "բարցրանալ", completion: true, spelling: true, autocorrection: true, learned: learned29).dropFirst().first?.word == "բարձրանալ", "Previously learned reviewed typo still marked")
expect(!BackspaceAvailability.canDelete(before: "", selection: nil, hasText: false), "Empty field does not delete or sound")
expect(!BackspaceAvailability.canDelete(before: "", selection: nil, hasText: true), "Start of nonempty field does not delete")
expect(BackspaceAvailability.canDelete(before: "ա", selection: nil, hasText: true), "Last character can be deleted")
expect(BackspaceAvailability.canDelete(before: "", selection: "բարև", hasText: true), "Selection can be deleted at start")
expect(BackspaceAvailability.canDelete(before: nil, selection: nil, hasText: true), "Withheld context permits deletion in nonempty field")
expect(!BackspaceAvailability.canDelete(before: nil, selection: nil, hasText: false), "Withheld empty field is silent")
expect(WordSuggestions.vocabularyCount >= 5000, "Offline dictionary contains at least 5000 unique forms")
expect(WordSuggestions.containsDictionaryWord("կաշխատենք"), "Regular conditional form is in dictionary")
expect(WordSuggestions.containsDictionaryWord("ուսումնասիրելու"), "Regular infinitive form is in dictionary")
expect(WordSuggestions.containsDictionaryWord("ճամպրուկներ"), "Everyday noun plural is in dictionary")
expect(WordSuggestions.containsDictionaryWord("ատամնաբույժ"), "Professional noun is in dictionary")
expect(WordSuggestions.automaticCorrection(for: "աղչիկ") == "աղջիկ", "Dictionary expansion preserves explicit correction")
expect(!WordSuggestions.containsDictionaryWord("աղչիկ"), "Reviewed typo must not enter generated dictionary")
expect(WordSuggestions.presentation(prefix: "աղչիկ", completion: true, spelling: true, autocorrection: true).contains { $0.word == "աղջիկ" && $0.role == .correction }, "Correction retains semantic role for font emphasis")
// 1.4.32: search geometry and language policy are independent.
let search32 = KeyboardFieldPolicy.resolve(supportedText: true, secure: false, search: true)
expect(search32 == .search && search32.allowsSuggestions, "Search supports manual suggestions")
expect(!search32.showsSuggestions(prefix: "", recent: []), "Empty search has no word suggestions")
expect(search32.showsSuggestions(prefix: "բար", recent: []), "Search prefix displays suggestions")
expect(search32.showsSuggestions(prefix: "", recent: ["բարև"]), "Search supports next-word suggestions")
expect(!search32.allowsLearning && !search32.allowsAutomaticReplacement, "Search not stored or silently rewritten")
expect(KeyboardFieldPolicy.resolve(supportedText: true, secure: true, search: true) == .restricted, "Secure field takes precedence")
expect(!KeyboardFieldPolicy.resolve(supportedText: false, secure: false, search: true).allowsSuggestions, "Restricted input cannot enable predictions")
expect(KeyboardFieldPolicy.ordinary.showsSuggestions(prefix: "", recent: []), "Normal empty field predictions preserved")
expect(!KeyboardFieldPolicy.returnEnabled(isSearchAction: true, automatically: false, hasText: false), "Empty search return disabled")
expect(KeyboardFieldPolicy.returnEnabled(isSearchAction: true, automatically: true, hasText: true), "Search return enabled with text")
expect(KeyboardFieldPolicy.returnEnabled(isSearchAction: false, automatically: false, hasText: false), "Normal empty return enabled")
expect(!KeyboardFieldPolicy.returnEnabled(isSearchAction: false, automatically: true, hasText: false), "Respect host automatic return trait")
for width in [320.0, 402.0, 430.0] {
    let g = KeyboardGeometry(width: width, landscape: false)
    expect(g.contentHeight(hasAccessory: false, compactSearch: true) == 223, "Stable initial search height")
    expect(g.contentHeight(hasAccessory: true, compactSearch: true) - g.contentTop(hasAccessory: true, compactSearch: true) == g.contentHeight(hasAccessory: false, compactSearch: true) - g.contentTop(hasAccessory: false, compactSearch: true), "Search suggestions preserve key row budget")
}
expect(WordSuggestions.presentation(prefix: "աղջ", completion: true, spelling: true, autocorrection: true).contains { $0.word == "աղջիկ" }, "Armenian query completion")

// Dictionary files are searched in place, without loading them.
func bytes(_ text: String) -> [UInt8] { Array(text.utf8) }
let tableURL = FileManager.default.temporaryDirectory.appendingPathComponent("haykeys-\(UUID().uuidString).tsv")
try! Data("ա\t3\nաբ\nաբգ\t12\nբար\nբարի\nբարև\t1\nև\t2\n".utf8).write(to: tableURL)
MappedTable(contentsOf: tableURL).read { table in
    expect(table.lineCount == 7, "Every line is a record")
    for word in ["ա", "աբ", "աբգ", "բար", "բարի", "բարև", "և"] { expect(table.contains(bytes(word)), "Binary search finds \(word)") }
    for word in ["", "աա", "աբգդ", "բա", "բարիկ", "ևա", "ա\t3", "z"] { expect(!table.contains(bytes(word)), "Binary search rejects '\(word)'") }
    expect(table.find(bytes("աբգ")).flatMap { table.number(at: $0 + 6) } == 12, "Rank follows the word")
    expect(table.find(bytes("աբ")).map { table.number(at: $0 + 4) } == .some(nil), "Unranked word has no rank")
    expect(table.words(withPrefix: bytes("բար")) == ["բար", "բարի", "բարև"], "Prefix range is complete")
    expect(table.words(withPrefix: bytes("ա"), limit: 2) == ["ա", "աբ"], "Prefix search respects the limit")
    expect(table.scan(prefix: bytes("բ"), limit: 2) == ["բար", "բարի"], "Sequential search keeps the file order")
    expect(table.range(withPrefix: bytes("գ")).isEmpty, "Unknown prefix is empty")
}
try! FileManager.default.removeItem(at: tableURL)
MappedTable(contentsOf: nil).read { expect($0.lineCount == 0 && !$0.contains(bytes("ա")) && $0.range(withPrefix: bytes("ա")).isEmpty, "Missing file is an empty table") }
MappedTable(words: ["բ", "ա"]).read { expect($0.contains(bytes("ա")) && $0.contains(bytes("բ")) && $0.lineCount == 2, "Compiled words are sorted") }

// Learning, saving and clearing run in the background without losing or restoring words.
let vocabularyDomain = "haykeys.tests.vocabulary.\(UUID().uuidString)"
let vocabularyDefaults = UserDefaults(suiteName: vocabularyDomain)!
func eventually(_ condition: () -> Bool) -> Bool {
    let end = Date().addingTimeInterval(5)
    while !condition(), Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.01)) }
    return condition()
}
var saved = PersonalVocabulary()
saved.record("մայրիկ")
saved.save(to: vocabularyDefaults)
let vocabularyStore = PersonalVocabularyStore(defaults: vocabularyDefaults, saveDelay: 60)
vocabularyStore.record("բարև", after: "", recent: [])
vocabularyStore.flush()
expect(PersonalVocabulary.load(from: vocabularyDefaults).words == ["մայրիկ": 1, "բարև": 1], "A word learned before loading keeps the saved dictionary")
expect(eventually { vocabularyStore.vocabulary.words.count == 2 }, "Learned words reach predictions")
vocabularyStore.record("տուն", after: "", recent: [])
vocabularyStore.clear()
vocabularyStore.flush()
RunLoop.main.run(until: Date().addingTimeInterval(0.05))
expect(vocabularyStore.vocabulary.words.isEmpty, "An earlier snapshot is not published after clearing")
expect(vocabularyDefaults.data(forKey: PersonalVocabulary.storageKey) == nil, "A pending save does not restore a cleared dictionary")
let debouncedStore = PersonalVocabularyStore(defaults: vocabularyDefaults, saveDelay: 0.01)
debouncedStore.record("տուն", after: "", recent: [])
expect(eventually { PersonalVocabulary.load(from: vocabularyDefaults).contains("տուն") }, "Learned words are saved without closing the keyboard")
vocabularyDefaults.removePersistentDomain(forName: vocabularyDomain)

print("PASS: \(assertions) core checks; vocabulary: \(WordSuggestions.vocabularyCount); phrases: \(WordSuggestions.conversationExampleCount)")
