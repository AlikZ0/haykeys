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
        switch self { case .small: return HKText.t("Маленький"); case .medium: return HKText.t("Средний"); case .large: return HKText.t("Большой") }
    }
    var shortTitle: String {
        switch self { case .small: return HKText.t("Мал."); case .medium: return HKText.t("Сред."); case .large: return HKText.t("Бол.") }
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
    static let transferBoardName = "com.haykeys.private.settings.v1"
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

/// Shared settings localization for the app and keyboard, independent of the Armenian layout.
enum HKText {
    static func language(for preferred: [String]) -> String {
        let supported = ["ru", "hy", "en", "de"]
        for identifier in preferred {
            let code = identifier.lowercased().split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map(String.init) ?? ""
            if supported.contains(code) { return code }
        }
        return "en"
    }
    private static let strings: [String: [String]] = [
        "Настройки HayKeys": ["HayKeys Settings", "HayKeys-ի կարգավորումներ", "HayKeys-Einstellungen"],
        "Настройки клавиатуры": ["Keyboard settings", "Ստեղնաշարի կարգավորումներ", "Tastatureinstellungen"],
        "Размер букв": ["Letter size", "Տառերի չափը", "Schriftgröße"],
        "Маленький": ["Small", "Փոքր", "Klein"],
        "Средний": ["Medium", "Միջին", "Mittel"],
        "Большой": ["Large", "Մեծ", "Groß"],
        "Мал.": ["Small", "Փոքր", "Klein"],
        "Сред.": ["Med.", "Միջին", "Mittel"],
        "Бол.": ["Large", "Մեծ", "Groß"],
        "Готово": ["Done", "Պատրաստ է", "Fertig"],
        "Подсказки слов": ["Word suggestions", "Բառերի հուշումներ", "Wortvorschläge"],
        "Правописание": ["Spell check", "Ուղղագրություն", "Rechtschreibung"],
        "Автокоррекция": ["Autocorrection", "Ինքնուղղում", "Autokorrektur"],
        "Звук клавиш": ["Key sounds", "Ստեղների ձայնը", "Tastentöne"],
        "Предпросмотр буфера": ["Clipboard preview", "Պատճենված տեքստի նախադիտում", "Zwischenablage-Vorschau"],
        "Обучение словам": ["Personal learning", "Անհատական ուսուցում", "Persönliches Lernen"],
        "Очистить личный словарь": ["Clear personal dictionary", "Մաքրել անձնական բառարանը", "Persönliches Wörterbuch löschen"],
        "Импорт настроек": ["Import settings", "Ներմուծել կարգավորումները", "Einstellungen importieren"],
        "Включите полный доступ": ["Enable full access", "Միացրեք ամբողջական հասանելիությունը", "Vollzugriff erlauben"],
        "Нет пакета / разрешите вставку": ["No settings / allow paste", "Կարգավորումներ չկան / թույլատրեք տեղադրումը", "Keine Daten / Einfügen erlauben"],
        "Настройки применены ✓": ["Settings applied ✓", "Կարգավորումները կիրառվել են ✓", "Einstellungen übernommen ✓"],
        "Личный словарь очищен ✓": ["Personal dictionary cleared ✓", "Անձնական բառարանը մաքրված է ✓", "Wörterbuch gelöscht ✓"],
        "Вставить из буфера": ["Paste from clipboard", "Տեղադրել պատճենված տեքստը", "Aus Zwischenablage einfügen"],
        "Разрешить вставку / повторить": ["Allow paste / retry", "Թույլատրել տեղադրումը / կրկնել", "Einfügen erlauben / erneut versuchen"],
        "Настройки синхронизируются автоматически": ["Settings sync automatically", "Կարգավորումները համաժամացվում են ինքնաբերաբար", "Einstellungen werden automatisch synchronisiert"],
        "Передать настройки": ["Transfer settings", "Փոխանցել կարգավորումները", "Einstellungen übertragen"],
        "Открыть клавиатуру": ["Open keyboard", "Բացել ստեղնաշարը", "Tastatur öffnen"],
        "Передать настройки и заменить буфер обмена?": ["Transfer settings and replace clipboard contents?", "Փոխանցե՞լ կարգավորումները և փոխարինել պատճենված բովանդակությունը։", "Einstellungen übertragen und Zwischenablage ersetzen?"],
        "Передать": ["Transfer", "Փոխանցել", "Übertragen"],
        "Отмена": ["Cancel", "Չեղարկել", "Abbrechen"],
        "Пакет подготовлен. Выберите HayKeys, нажмите ⚙ и «Импорт настроек».": ["Ready. Select HayKeys, tap ⚙, then Import settings.", "Փաթեթը պատրաստ է։ Ընտրեք HayKeys-ը, սեղմեք ⚙ և ներմուծեք կարգավորումները։", "Bereit. HayKeys auswählen, ⚙ antippen und Einstellungen importieren."],
        "Настройки передаются через отдельный буфер HayKeys и не заменяют скопированный текст. Включите полный доступ, передайте настройки и нажмите ⚙ → Импорт настроек. Если импорт недоступен, измените параметры прямо на клавиатуре.": ["Settings use a separate HayKeys pasteboard and do not replace copied text. Enable full access, transfer settings, then tap ⚙ → Import settings. If import is unavailable, change settings directly on the keyboard.", "Կարգավորումները փոխանցվում են HayKeys-ի առանձին բուֆերով և չեն փոխարինում պատճենված տեքստը։ Միացրեք ամբողջական հասանելիությունը, փոխանցեք կարգավորումները և սեղմեք ⚙ → Ներմուծել կարգավորումները։ Եթե ներմուծումը հասանելի չէ, փոխեք կարգավորումները ստեղնաշարի վրա։", "Einstellungen nutzen eine separate HayKeys-Zwischenablage und ersetzen kopierten Text nicht. Vollzugriff aktivieren, Einstellungen übertragen und ⚙ → Einstellungen importieren wählen. Falls nicht verfügbar, direkt auf der Tastatur ändern."],
        "Нет пакета — настройте вручную": ["No package — set manually", "Փաթեթ չկա․ կարգավորեք ձեռքով", "Kein Paket – manuell einstellen"],
        "Передача недоступна. Измените настройки на клавиатуре.": ["Transfer unavailable. Change settings on the keyboard.", "Փոխանցումն անհասանելի է։ Փոխեք կարգավորումները ստեղնաշարի վրա։", "Übertragung nicht verfügbar. Einstellungen auf der Tastatur ändern."],
        "После 10 использований слово получает повышенный приоритет в подходящем контексте. Уже введённые слова не навязываются повторно. Статистика остаётся на устройстве.": ["After 10 uses, a word gets higher priority in a suitable context. Recently entered words are not forced again. Statistics stay on this device.", "10 օգտագործումից հետո բառը ստանում է ավելի բարձր առաջնահերթություն համապատասխան համատեքստում։ Վերջերս մուտքագրված բառերը չեն պարտադրվում կրկին։ Վիճակագրությունը մնում է սարքում։", "Nach 10 Verwendungen erhält ein Wort im passenden Kontext Vorrang. Kürzlich eingegebene Wörter werden nicht erneut aufgezwungen. Die Statistik bleibt auf dem Gerät."],
        "Удерживайте для открытия всех настроек HayKeys": ["Hold to open HayKeys settings", "Պահեք՝ HayKeys-ի կարգավորումները բացելու համար", "Gedrückt halten für HayKeys-Einstellungen"],
    ]
    static func t(_ russian: String, preferred: [String] = Locale.preferredLanguages) -> String {
        switch language(for: preferred) {
        case "ru": return russian
        case "hy": return strings[russian]?[1] ?? russian
        case "de": return strings[russian]?[2] ?? russian
        default: return strings[russian]?[0] ?? russian
        }
    }
}
