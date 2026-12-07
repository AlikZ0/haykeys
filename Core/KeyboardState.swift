import Foundation

enum KeyboardPage: Equatable {
    case letters, numbers, symbols
}

enum ShiftMode: Equatable {
    case off, once, locked
}

struct KeyboardState {
    private(set) var page: KeyboardPage = .letters
    private(set) var shift: ShiftMode = .off
    private var lastShiftTap: TimeInterval?

    mutating func selectPage(_ newPage: KeyboardPage) {
        page = newPage
        lastShiftTap = nil
    }

    mutating func tapShift(at time: TimeInterval) {
        guard page == .letters else { return }
        if shift == .locked {
            shift = .off
            lastShiftTap = nil
        } else if shift == .once,
                  let previous = lastShiftTap,
                  (0...0.32).contains(time - previous) {
            shift = .locked
            lastShiftTap = nil
        } else {
            shift = shift == .off ? .once : .off
            lastShiftTap = time
        }
    }

    func output(for text: String) -> String {
        guard page == .letters, shift != .off else { return text }
        return text.uppercased()
    }

    mutating func didInsert(_ text: String) {
        lastShiftTap = nil
        if shift == .once, text.unicodeScalars.contains(where: { CharacterSet.letters.contains($0) }) {
            shift = .off
        }
    }
}

/// A field may request a light keyboard even while its surrounding UI is dark.
/// Keep the extension dark whenever the interface or the field requests dark.
enum KeyboardTheme: Equatable {
    case light, dark

    static func resolve(interfaceIsDark: Bool, fieldRequestsDark: Bool) -> KeyboardTheme {
        interfaceIsDark || fieldRequestsDark ? .dark : .light
    }
}

struct KeyboardRenderSnapshot: Equatable {
    let page: KeyboardPage
    let shift: ShiftMode
    let theme: KeyboardTheme
}

struct KeyboardRenderChanges {
    let labels: Bool
    let colors: Bool
    let shift: Bool
}

/// Text edits don't change key artwork unless they consume one-shot Shift.
struct KeyboardRenderCache {
    private var previous: KeyboardRenderSnapshot?

    mutating func update(_ next: KeyboardRenderSnapshot) -> KeyboardRenderChanges {
        let changes = KeyboardRenderChanges(
            labels: previous?.page != next.page || previous?.shift != next.shift,
            colors: previous?.theme != next.theme,
            shift: previous?.shift != next.shift
        )
        previous = next
        return changes
    }

    mutating func reset() { previous = nil }
}

/// One hold owns one session; a callback from an old hold must never delete text.
/// The repeat count avoids reading a device uptime API just to change cadence.
struct BackspaceRepeatState {
    static let initialDelay: TimeInterval = 0.4
    static let normalInterval: TimeInterval = 0.075
    static let acceleratedInterval: TimeInterval = 0.04
    static let repeatsBeforeAcceleration = 16

    private var generation: UInt64 = 0
    private var activeSession: UInt64?
    private var completedRepeats = 0

    mutating func begin() -> UInt64 {
        generation &+= 1
        activeSession = generation
        completedRepeats = 0
        return generation
    }

    func isActive(session: UInt64) -> Bool { activeSession == session }

    mutating func delayAfterRepeat(session: UInt64) -> TimeInterval? {
        guard isActive(session: session) else { return nil }
        completedRepeats = min(completedRepeats + 1, Self.repeatsBeforeAcceleration)
        return completedRepeats < Self.repeatsBeforeAcceleration
            ? Self.normalInterval : Self.acceleratedInterval
    }

    mutating func cancel() {
        activeSession = nil
        completedRepeats = 0
    }
}

/// Converts a deliberate double-space after an Armenian word into the Armenian full stop.
/// It only acts when the proxy exposes one trailing space and the same document is active.
struct ArmenianDoubleSpaceState {
    static let maximumInterval: TimeInterval = 0.35

    private var lastTapAt: TimeInterval?
    private var lastDocumentIdentifier: UUID?

    mutating func shouldReplaceSecondSpace(
        at time: TimeInterval,
        documentIdentifier: UUID,
        contextBeforeInput: @autoclosure () -> String?
    ) -> Bool {
        let withinInterval: Bool
        if let lastTapAt {
            withinInterval = time >= lastTapAt && time - lastTapAt <= Self.maximumInterval
        } else {
            withinInterval = false
        }
        let sameDocument = lastDocumentIdentifier == documentIdentifier
        let context = withinInterval && sameDocument ? (contextBeforeInput() ?? "") : ""
        let hasSingleTrailingSpace = context.hasSuffix(" ") && !context.hasSuffix("  ")
        let textBeforeSpace = context.dropLast()
        let previousCharacter = textBeforeSpace.last
        let afterArmenianLetter = previousCharacter.map(Self.isArmenianLetter) ?? false
        let shouldReplace = withinInterval && sameDocument && hasSingleTrailingSpace && afterArmenianLetter

        if shouldReplace {
            reset()
        } else {
            // The current tap becomes the first tap of a possible new pair.
            lastTapAt = time
            lastDocumentIdentifier = documentIdentifier
        }
        return shouldReplace
    }

    mutating func reset() {
        lastTapAt = nil
        lastDocumentIdentifier = nil
    }

    private static func isArmenianLetter(_ character: Character) -> Bool {
        guard let firstScalar = character.unicodeScalars.first else { return false }
        return firstScalar.value >= 0x0531 && firstScalar.value <= 0x0587 &&
            CharacterSet.letters.contains(firstScalar)
    }
}

/// A known empty prefix means the cursor is at the start, even if text follows.
/// When the host withholds context, use hasText rather than treating nil as empty.
enum BackspaceAvailability {
    static func canDelete(before: String?, selection: String?, hasText: Bool) -> Bool {
        if let selection, !selection.isEmpty { return true }
        if let before { return !before.isEmpty }
        return hasText
    }
}
