import Foundation

enum KeyboardSettings {
    static let completionKey = "haykeys.completion.v1"
    static let autocorrectionKey = "haykeys.autocorrection.v1"
    static let spellingKey = "haykeys.spelling.v1"
    static func languageFeatureEnabled(stored: Bool?) -> Bool { stored ?? true }
    static let learningKey = "haykeys.learning.enabled.v1"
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


/// A single preference model used by the app, the keyboard and the explicit transfer.
struct KeyboardPreferences: Codable, Equatable {
    var completion = true
    var spelling = true
    var autocorrection = true
    var sound = true
    var clipboard = true
    var size = LetterSize.medium.rawValue
    // Optional for decoding preference transfers made by older versions.
    var learning: Bool? = true
    static let transferType = "com.haykeys.preferences.v1"
    static let clipboardKey = "haykeys.clipboard.preview.v3"
    static let groupKey = "HayKeysAppGroup"

    static var sharedDefaults: UserDefaults? {
        #if os(iOS)
        guard let id = Bundle.main.object(forInfoDictionaryKey: groupKey) as? String,
              id.hasPrefix("group."), FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id) != nil else { return nil }
        return UserDefaults(suiteName: id)
        #else
        return nil
        #endif
    }

    static func load(from defaults: UserDefaults = .standard, shared: UserDefaults? = sharedDefaults) -> Self {
        func value(_ key: String) -> Bool { (shared?.object(forKey: key) as? Bool) ?? (defaults.object(forKey: key) as? Bool) ?? true }
        return Self(completion: value(KeyboardSettings.completionKey), spelling: value(KeyboardSettings.spellingKey),
                    autocorrection: value(KeyboardSettings.autocorrectionKey), sound: value(KeyboardSettings.soundKey),
                    clipboard: value(clipboardKey), size: LetterSize.resolve(shared?.string(forKey: LetterSize.storageKey) ?? defaults.string(forKey: LetterSize.storageKey)).rawValue,
                    learning: value(KeyboardSettings.learningKey))
    }

    func save(to defaults: UserDefaults = .standard, shared: UserDefaults? = sharedDefaults) {
        for store in [defaults, shared].compactMap({ $0 }) {
            store.set(completion, forKey: KeyboardSettings.completionKey)
            store.set(spelling, forKey: KeyboardSettings.spellingKey)
            store.set(autocorrection, forKey: KeyboardSettings.autocorrectionKey)
            store.set(sound, forKey: KeyboardSettings.soundKey)
            store.set(clipboard, forKey: Self.clipboardKey)
            if let learning { store.set(learning, forKey: KeyboardSettings.learningKey) }
            store.set(LetterSize.resolve(size).rawValue, forKey: LetterSize.storageKey)
        }
    }

    func transferData() -> Data? { try? JSONEncoder().encode(self) }
    static func fromTransfer(_ data: Data) -> Self? {
        guard data.count <= 2048, let value = try? JSONDecoder().decode(Self.self, from: data), LetterSize(rawValue: value.size) != nil else { return nil }
        return value
    }
}
