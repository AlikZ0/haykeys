import Foundation

enum KeyboardSettings {
    static let soundKey = "haykeys.sound.enabled.v1"
    static func soundEnabled(stored: Bool?) -> Bool { stored ?? true }
}

/// An explicit settings transaction in the containing app's dedicated input field.
/// No app-group entitlement, clipboard or shared file access is involved.
struct SoundSettingsRequest: Equatable {
    let id: UUID
    let enabled: Bool
    var payload: String { "~HayKeys.Sound.v1|\(id.uuidString)|\(enabled ? "1" : "0")~" }
    var acknowledgement: String { "~HayKeys.Sound.applied|\(id.uuidString)~" }

    init(enabled: Bool, id: UUID = UUID()) {
        self.id = id
        self.enabled = enabled
    }

    static func parse(_ value: String) -> SoundSettingsRequest? {
        let parts = value.split(separator: "|", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0] == "~HayKeys.Sound.v1",
              let id = UUID(uuidString: String(parts[1])),
              parts[2] == "0~" || parts[2] == "1~" else { return nil }
        let request = SoundSettingsRequest(enabled: parts[2] == "1~", id: id)
        return request.payload == value ? request : nil
    }
}

/// Font preference is stored independently by the app and keyboard extension.
enum LetterSize: String, CaseIterable {
    case small, medium, large
    static let storageKey = "haykeys.letterSize.v1"
    static func resolve(_ stored: String?) -> Self { stored.flatMap(Self.init(rawValue:)) ?? .medium }
    var title: String {
        switch self { case .small: return "Маленький"; case .medium: return "Средний"; case .large: return "Большой" }
    }
    func points(narrow: Bool, landscape: Bool) -> Double {
        switch self {
        case .small: return landscape ? 21 : (narrow ? 20 : 22)
        case .medium: return landscape ? 21.5 : (narrow ? 21.5 : 23)
        case .large: return landscape ? 22 : (narrow ? 23 : 24)
        }
    }
}

struct LetterSizeRequest: Equatable {
    let size: LetterSize
    let id: UUID
    init(size: LetterSize, id: UUID = UUID()) { self.size = size; self.id = id }
    var payload: String { "~HayKeys.Size.v1|\(id.uuidString)|\(size.rawValue)~" }
    var acknowledgement: String { "~HayKeys.Size.applied|\(id.uuidString)~" }
    static func parse(_ value: String) -> Self? {
        let parts = value.split(separator: "|", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0] == "~HayKeys.Size.v1", let id = UUID(uuidString: String(parts[1])), parts[2].hasSuffix("~"), let size = LetterSize(rawValue: String(parts[2].dropLast())) else { return nil }
        let request = Self(size: size, id: id)
        return request.payload == value ? request : nil
    }
}
