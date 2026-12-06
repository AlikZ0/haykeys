import Foundation

enum KeyboardSettings {
    static let completionKey = "haykeys.completion.v1"
    static let autocorrectionKey = "haykeys.autocorrection.v1"
    static let spellingKey = "haykeys.spelling.v1"
    static func languageFeatureEnabled(stored: Bool?) -> Bool { stored ?? true }
    static let soundKey = "haykeys.sound.enabled.v1"
    static func soundEnabled(stored: Bool?) -> Bool { stored ?? true }
}

/// Preference stored directly in the keyboard extension.
enum LetterSize: String, CaseIterable {
    case small, medium, large
    static let storageKey = "haykeys.letterSize.v1"
    static func resolve(_ stored: String?) -> Self { stored.flatMap(Self.init(rawValue:)) ?? .medium }
    var title: String {
        switch self { case .small: return "Маленький"; case .medium: return "Средний"; case .large: return "Большой" }
    }
    var shortTitle: String {
        switch self { case .small: return "Мал."; case .medium: return "Сред."; case .large: return "Бол." }
    }
    func points(narrow: Bool, landscape: Bool) -> Double {
        switch self {
        case .small: return landscape ? 21 : (narrow ? 20 : 22)
        case .medium: return landscape ? 23 : (narrow ? 22 : 24)
        case .large: return landscape ? 25 : (narrow ? 24 : 26)
        }
    }
}

