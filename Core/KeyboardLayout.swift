import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// Letter positions and the punctuation row follow the user's latest photo.
enum KeyboardLayout {
    /// A permanent key in the first row, replacing the hyphen.
    static let ligature = "և"

    static let letterRows: [[String]] = [
        ["՝", "։", "ձ", "յ", "՛", ",", "և", "«", "»", "օ", "ռ", "ժ"],
        ["խ", "վ", "է", "ր", "դ", "ե", "ը", "ի", "ո", "բ", "չ", "ջ"],
        ["ա", "ս", "տ", "ֆ", "կ", "հ", "ճ", "ք", "լ", "թ", "փ"],
        ["զ", "ց", "գ", "ւ", "պ", "ն", "մ", "շ", "ղ", "ծ"]
    ]

    // System-style three-row numeric and symbol pages; Armenian letters keep four rows.
    static let numberRows: [[String]] = [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["-", "/", ":", ";", "(", ")", "֏", "&", "@", "\""],
        [".", ",", "?", "!", "'"]
    ]

    static let symbolRows: [[String]] = [
        ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="],
        ["_", "\\", "|", "~", "<", ">", "€", "£", "¥", "֏", "₽", "$"] ,
        ["՝", "։", "՛", "՜", "՞", "…", "«", "»", "©", "±"]
    ]

    // Secondary symbols are accessible by holding a related visible key.
    static let symbolAlternates: [String: [String]] = [
        "©": ["®", "™", "°", "§", "№"], "±": ["×", "÷"],
        "…": ["•"], "«": ["“", "‘"], "»": ["”", "’"]
    ]

    static func visibleRows(for page: KeyboardPage) -> [[String]] {
        rows(for: page)
    }

    static func preferredHeight(for page: KeyboardPage, geometry: KeyboardGeometry) -> Double {
        page == .letters ? geometry.preferredHeight : (geometry.landscape ? 152 : 211)
    }

    static func rows(for page: KeyboardPage) -> [[String]] {
        switch page {
        case .letters: return letterRows
        case .numbers: return numberRows
        case .symbols: return symbolRows
        }
    }
}

/// Shared sizing rules; kept free of UIKit so row alignment can be checked on CI.
struct KeyboardGeometry {
    let width: Double
    let landscape: Bool

    var narrow: Bool { width < 350 }
    var sideInset: Double { 6 }
    var keyGap: Double { landscape ? 5 : (narrow ? 3.5 : 4) }
    var rowGap: Double { landscape ? 5 : 6 }
    var keyHeight: Double { landscape ? 32 : 35 }
    var topInset: Double { landscape ? 8 : 14 }
    var bottomInset: Double { 0 }
    var fontSize: Double { landscape ? 22 : (narrow ? 23 : 24) }
    var preferredHeight: Double { topInset + 5 * keyHeight + 4 * rowGap + bottomInset }
    // One vertical budget: the accessory replaces the normal top gutter.
    var accessoryHeight: Double { 36 }
    func contentTop(hasAccessory: Bool, compactSearch: Bool = false) -> Double {
        hasAccessory ? accessoryHeight + 2 : (landscape ? 8 : (compactSearch ? 24 : 10))
    }
    func contentHeight(hasAccessory: Bool, compactSearch: Bool = false) -> Double {
        preferredHeight - topInset + contentTop(hasAccessory: hasAccessory, compactSearch: compactSearch)
    }
    var keyWidth: Double { max(0, (width - 2 * sideInset - 11 * keyGap) / 12) }

    func inset(for keyCount: Int) -> Double {
        max(0, Double(12 - keyCount) * (keyWidth + keyGap) / 2)
    }

    // The row with Shift and Delete. As on the iOS keyboard, these two keys are wider than the keys
    // between them and stand further away, which prevents accidental taps at the edges.
    var edgeKeyGap: Double { keyGap + 5 }
    var edgeRowGap: Double { keyGap - 1 }
    /// Width of Shift and Delete relative to the `count` keys between them.
    /// The five punctuation keys of the numeric page leave enough room for equal widths.
    static func edgeKeyRatio(for count: Int) -> Double { count < 10 ? 1 : 1.45 }
    /// Resulting width of the keys between Shift and Delete.
    func edgeRowKeyWidth(for count: Int) -> Double {
        let gaps = 2 * edgeKeyGap + Double(count - 1) * edgeRowGap
        return max(0, (width - 2 * sideInset - gaps) / (Double(count) + 2 * Self.edgeKeyRatio(for: count)))
    }
}

/// Pop-up with the pressed character, shaped as on the iOS keyboard: a wide head above the key
/// that narrows down to the key itself. iOS does not let an extension draw above its own view,
/// so in the top row the head moves down over the key when there is not enough room.
struct KeyCalloutGeometry {
    static let neck: CGFloat = 7
    static let headRadius: CGFloat = 10
    static let stemRadius: CGFloat = 8

    let head: CGRect
    /// The part over the key; nil when the head itself reaches the bottom of the key.
    let stem: CGRect?
    /// Room for the character.
    let text: CGRect
    let fontSize: CGFloat

    init(key: CGRect, keyFontSize: CGFloat, keyboardWidth: CGFloat) {
        let margin: CGFloat = 2
        let width = max(key.width + 12, min(key.width + 20, 56))
        let height = min(key.height + 11, 50)
        // At the screen edges the head moves inwards while the stem stays on the key.
        let x = min(max(key.midX - width / 2, margin), keyboardWidth - margin - width)
        let y = max(key.minY - Self.neck - height, margin)
        let stemTop = y + height + Self.neck
        if stemTop > key.maxY - Self.stemRadius {
            head = CGRect(x: x, y: y, width: width, height: key.maxY - y)
            stem = nil
        } else {
            head = CGRect(x: x, y: y, width: width, height: height)
            stem = CGRect(x: key.minX, y: stemTop, width: key.width, height: key.maxY - stemTop)
        }
        text = CGRect(x: x + 4, y: y, width: width - 8, height: min(height, head.height))
        fontSize = min(keyFontSize * 1.35, text.height * 0.82)
    }
}

/// Search presentation must not disable explicit language suggestions.
/// Search queries are not persisted or silently rewritten.
enum KeyboardFieldPolicy: Equatable {
    case ordinary, search, restricted

    static func resolve(supportedText: Bool, secure: Bool, search: Bool) -> Self {
        guard supportedText && !secure else { return .restricted }
        return search ? .search : .ordinary
    }

    var allowsSuggestions: Bool { self != .restricted }
    var allowsLearning: Bool { self == .ordinary }
    var allowsAutomaticReplacement: Bool { self == .ordinary }

    func showsSuggestions(prefix: String, recent: [String]) -> Bool {
        allowsSuggestions && (self != .search || !prefix.isEmpty || !recent.isEmpty)
    }

    static func returnEnabled(isSearchAction: Bool, automatically: Bool, hasText: Bool) -> Bool {
        hasText || !(isSearchAction || automatically)
    }
}
