import Foundation

struct ClipboardEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let text: String
    let date: Date
    var isPinned: Bool

    init(id: UUID = UUID(), text: String, date: Date = Date(), isPinned: Bool = false) {
        self.id = id
        self.text = text
        self.date = date
        self.isPinned = isPinned
    }

    private enum CodingKeys: String, CodingKey {
        case id, text, date, isPinned
    }

    // Files created before pinned entries existed decode with isPinned = false.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        text = try values.decode(String.self, forKey: .text)
        date = try values.decode(Date.self, forKey: .date)
        isPinned = try values.decodeIfPresent(Bool.self, forKey: .isPinned) ?? false
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id)
        try values.encode(text, forKey: .text)
        try values.encode(date, forKey: .date)
        try values.encode(isPinned, forKey: .isPinned)
    }
}

/// Last 100 distinct text values, newest first; pinned entries are protected from eviction.
struct ClipboardHistory: Codable {
    static let limit = 100
    static let pinnedLimit = 10
    private(set) var entries: [ClipboardEntry] = []

    var pinnedCount: Int { entries.reduce(into: 0) { if $1.isPinned { $0 += 1 } } }

    static func normalized(from saved: ClipboardHistory) -> ClipboardHistory {
        var normalized = ClipboardHistory()
        for item in saved.entries.reversed() {
            normalized.add(item.text, date: item.date)
            if item.isPinned,
               let normalizedID = normalized.entries.first(where: { $0.text == item.text })?.id {
                _ = normalized.setPinned(true, id: normalizedID)
            }
        }
        return normalized
    }

    mutating func add(_ text: String, date: Date = Date()) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let existing = entries.first { $0.text == text }
        entries.removeAll { $0.text == text }
        let entry = ClipboardEntry(
            id: existing?.id ?? UUID(),
            text: text,
            date: date,
            isPinned: existing?.isPinned ?? false
        )
        if entry.isPinned {
            entries.insert(entry, at: 0)
        } else {
            let insertionIndex = entries.firstIndex(where: { !$0.isPinned }) ?? entries.endIndex
            entries.insert(entry, at: insertionIndex)
        }
        trimToLimit()
    }

    /// Returns false only when the user tries to exceed the pinned-entry limit.
    @discardableResult
    mutating func setPinned(_ pinned: Bool, id: UUID) -> Bool {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return true }
        guard entries[index].isPinned != pinned else { return true }
        if pinned && pinnedCount >= Self.pinnedLimit { return false }

        var entry = entries.remove(at: index)
        entry.isPinned = pinned
        if pinned {
            entries.insert(entry, at: 0)
        } else {
            let insertionIndex = entries.firstIndex(where: { !$0.isPinned }) ?? entries.endIndex
            entries.insert(entry, at: insertionIndex)
        }
        trimToLimit()
        return true
    }

    mutating func remove(id: UUID) { entries.removeAll { $0.id == id } }
    mutating func clear() { entries.removeAll() }

    private mutating func trimToLimit() {
        while entries.count > Self.limit {
            guard let oldestUnpinned = entries.lastIndex(where: { !$0.isPinned }) else { break }
            entries.remove(at: oldestUnpinned)
        }
    }
}

/// A display-only summary; insertion always uses the original value.
enum ClipboardPreview {
    static func title(for value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let url = URL(string: trimmed), let scheme = url.scheme?.lowercased(),
           ["http", "https"].contains(scheme), let host = url.host, !host.isEmpty,
           trimmed.rangeOfCharacter(from: .whitespacesAndNewlines) == nil { return host }
        let line = trimmed.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        return String(line.prefix(100))
    }
}


/// A preview and its exact insertion value belong to a single pasteboard revision.
/// Never create an offer for missing, whitespace-only or inaccessible content.
struct ClipboardOffer: Equatable {
    let text: String
    let title: String
    let changeCount: Int

    init?(value: String?, changeCount: Int) {
        guard let value, let title = ClipboardPreview.title(for: value) else { return nil }
        self.text = value
        self.title = title
        self.changeCount = changeCount
    }

    func insertionText(currentChange: Int) -> String? {
        currentChange == changeCount ? text : nil
    }
}

/// Pure read-side session. Never owns or mutates the system pasteboard.
/// A new revision invalidates the old value; a failed read is not retried on every tick.
struct ClipboardPreviewSession {
    private(set) var revision: Int?
    private(set) var offer: ClipboardOffer?
    private var attempted = false
    var needsRead: Bool { !attempted }

    mutating func reset() { self = Self() }

    @discardableResult
    mutating func observe(_ change: Int) -> Bool {
        guard revision != change else { return false }
        revision = change
        offer = nil
        attempted = false
        return true
    }

    mutating func beginRead(_ change: Int) -> Bool {
        observe(change)
        guard !attempted else { return false }
        attempted = true
        return true
    }

    mutating func completeRead(_ value: String?, requested: Int, current: Int) {
        guard revision == requested else { return }
        guard requested == current else { observe(current); return }
        offer = ClipboardOffer(value: value, changeCount: requested)
    }

    mutating func consume(_ change: Int) {
        guard revision == change else { return }
        offer = nil
        attempted = true
    }
}
