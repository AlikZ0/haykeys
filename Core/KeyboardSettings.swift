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
        case .medium: return landscape ? 24 : (narrow ? 24 : 26)
        case .large: return landscape ? 26 : (narrow ? 26 : 28)
        }
    }
}


/// Keyboard-owned preferences; legacy shared values are read only as a fallback.
struct KeyboardPreferences: Equatable {
    var completion = true
    var spelling = true
    var autocorrection = true
    var sound = true
    var clipboard = false
    var size = LetterSize.medium.rawValue
    var learning: Bool? = false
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
        func value(_ key: String, fallback: Bool = true) -> Bool { (defaults.object(forKey: key) as? Bool) ?? (shared?.object(forKey: key) as? Bool) ?? fallback }
        return Self(completion: value(KeyboardSettings.completionKey), spelling: value(KeyboardSettings.spellingKey),
                    autocorrection: value(KeyboardSettings.autocorrectionKey), sound: value(KeyboardSettings.soundKey),
                    clipboard: value(clipboardKey, fallback: false), size: LetterSize.resolve(defaults.string(forKey: LetterSize.storageKey) ?? shared?.string(forKey: LetterSize.storageKey)).rawValue,
                    learning: value(KeyboardSettings.learningKey, fallback: false))
    }

    func save(to defaults: UserDefaults = .standard) {
        defaults.set(completion, forKey: KeyboardSettings.completionKey)
        defaults.set(spelling, forKey: KeyboardSettings.spellingKey)
        defaults.set(autocorrection, forKey: KeyboardSettings.autocorrectionKey)
        defaults.set(sound, forKey: KeyboardSettings.soundKey)
        defaults.set(clipboard, forKey: Self.clipboardKey)
        if let learning { defaults.set(learning, forKey: KeyboardSettings.learningKey) }
        defaults.set(LetterSize.resolve(size).rawValue, forKey: LetterSize.storageKey)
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
        "Все настройки находятся на клавиатуре HayKeys. Выберите клавиатуру через 🌐 и нажмите ⚙ рядом с 123. Изменения сохраняются автоматически.": ["All settings are on the HayKeys keyboard. Select it using 🌐, then tap ⚙ next to 123. Changes are saved automatically.", "Բոլոր կարգավորումները HayKeys ստեղնաշարի վրա են։ Ընտրեք այն 🌐-ով և սեղմեք 123-ի կողքի ⚙ կոճակը։ Փոփոխություններն ինքնաբերաբար պահպանվում են։", "Alle Einstellungen befinden sich auf der HayKeys-Tastatur. Wählen Sie sie über 🌐 und tippen Sie auf ⚙ neben 123. Änderungen werden automatisch gespeichert."],
        "Как работает HayKeys": ["How HayKeys works", "Ինչպես է աշխատում HayKeys-ը", "So funktioniert HayKeys"],
        "Подсказки в контексте": ["Contextual suggestions", "Համատեքստային հուշումներ", "Kontextbezogene Vorschläge"],
        "Введите несколько букв или завершите слово пробелом. HayKeys предлагает до трёх вариантов, учитывая до трёх предыдущих слов и частоту сочетаний.": ["Type a few letters or finish a word with a space. HayKeys suggests up to three options using up to three preceding words and phrase frequencies.", "Մուտքագրեք մի քանի տառ կամ ավարտեք բառը բացատով։ HayKeys-ն առաջարկում է մինչև երեք տարբերակ՝ հաշվի առնելով մինչև երեք նախորդ բառերն ու բառակապակցությունների հաճախականությունը։", "Geben Sie einige Buchstaben ein oder schließen Sie ein Wort mit einem Leerzeichen ab. HayKeys schlägt bis zu drei Varianten vor und berücksichtigt bis zu drei vorherige Wörter sowie die Häufigkeit von Wortfolgen."],
        "Ваш стиль общения": ["Your writing style", "Ձեր հաղորդակցման ոճը", "Ihr Schreibstil"],
        "Слова, завершённые при наборе через HayKeys, и выбранные подсказки учитываются локально. После десяти использований слово получает дополнительный приоритет в подходящем контексте, а не во всех подсказках подряд.": ["Completed words typed with HayKeys and selected suggestions are counted locally. After ten uses, a word gets extra priority in relevant contexts, not in every suggestion.", "HayKeys-ով ավարտված բառերն ու ընտրված հուշումները հաշվառվում են սարքում։ Տասը օգտագործումից հետո բառը համապատասխան համատեքստում լրացուցիչ առաջնահերթություն է ստանում, ոչ թե բոլոր հուշումներում։", "Mit HayKeys abgeschlossene Wörter und gewählte Vorschläge werden lokal gezählt. Nach zehn Verwendungen erhält ein Wort im passenden Kontext mehr Gewicht, nicht in allen Vorschlägen."],
        "Словарь и автокоррекция": ["Dictionary and autocorrection", "Բառարան և ինքնուղղում", "Wörterbuch und Autokorrektur"],
        "Встроенный словарь и языковые корпуса помогают продолжать фразы и находить опечатки. Автокоррекция заменяет только достаточно уверенные варианты при завершении слова. Неоднозначные варианты можно выбрать вручную.": ["The built-in dictionary and language corpora help complete phrases and find typos. Autocorrection applies only sufficiently confident replacements at word boundaries. Other options can be selected manually.", "Ներկառուցված բառարանն ու լեզվական կորպուսները օգնում են շարունակել արտահայտությունները և գտնել վրիպակները։ Ինքնուղղումը բառի ավարտին փոխարինում է միայն բավարար վստահությամբ տարբերակները։ Մյուս տարբերակները կարող եք ընտրել ձեռքով։", "Das integrierte Wörterbuch und Sprachkorpora helfen, Wortfolgen zu ergänzen und Tippfehler zu finden. Die Autokorrektur ersetzt nur hinreichend sichere Varianten am Wortende. Andere Varianten können manuell gewählt werden."],
        "Локальная обработка": ["On-device processing", "Մշակում սարքում", "Lokale Verarbeitung"],
        "Подсказки работают без интернета. Личное обучение хранит счётчики слов и коротких сочетаний на устройстве, не отправляет сообщения на сервер. Обучение можно выключить, а личный словарь очистить в настройках клавиатуры.": ["Suggestions work offline. Personal learning stores word and short phrase counts on the device and does not send messages to a server. Disable learning or clear the personal dictionary in keyboard settings.", "Հուշումներն աշխատում են առանց համացանցի։ Անհատական ուսուցումը սարքում պահում է բառերի և կարճ բառակապակցությունների հաշվիչները և հաղորդագրություններ չի ուղարկում սերվեր։ Ուսուցումը կարող եք անջատել, իսկ անձնական բառարանը՝ մաքրել ստեղնաշարի կարգավորումներում։", "Vorschläge funktionieren offline. Persönliches Lernen speichert Zähler für Wörter und kurze Wortfolgen auf dem Gerät und sendet keine Nachrichten an einen Server. Das Lernen kann deaktiviert und das persönliche Wörterbuch in den Tastatureinstellungen gelöscht werden."],
        "Буфер обмена": ["Clipboard", "Փոխանակման բուֆեր", "Zwischenablage"],
        "Когда доступ разрешён и в буфере есть текст, над клавишами появляется предпросмотр. Нажмите на него для вставки полного текста. Полный доступ требуется только для функций, которым он необходим, а обычный набор работает без него.": ["When access is allowed and text is available, a preview appears above the keys. Tap it to insert the full text. Ordinary typing works without Full Access.", "Երբ հասանելիությունը թույլատրված է և բուֆերում տեքստ կա, ստեղների վերևում երևում է նախադիտումը։ Սեղմեք այն՝ ամբողջ տեքստը տեղադրելու համար։ Սովորական մուտքագրումն աշխատում է առանց ամբողջական հասանելիության։", "Wenn der Zugriff erlaubt ist und Text vorliegt, erscheint eine Vorschau über den Tasten. Tippen Sie darauf, um den vollständigen Text einzufügen. Normales Tippen funktioniert ohne Vollzugriff."],
        "История буфера сохраняет только тексты, которые вы сами добавили в неё.": ["Clipboard history stores only texts you explicitly add.", "Բուֆերի պատմությունը պահում է միայն ձեր կողմից ավելացված տեքստերը։", "Der Zwischenablageverlauf speichert nur Texte, die Sie ausdrücklich hinzufügen."],
        "Словоформы во внешней базе": ["Word forms in the external lexicon", "Բառաձևեր արտաքին բառարանում", "Wortformen im externen Wörterbuch"],
        "Сочетания слов в языковом корпусе": ["Word sequences in the language corpus", "Բառակապակցություններ լեզվական կորպուսում", "Wortfolgen im Sprachkorpus"],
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
        "Оставить исходное слово": ["Keep original word", "Պահել սկզբնական բառը", "Ursprüngliches Wort behalten"],
        "Исправить слово": ["Correct word", "Ուղղել բառը", "Wort korrigieren"],
        "Правописание": ["Spell check", "Ուղղագրություն", "Rechtschreibung"],
        "Автокоррекция": ["Autocorrection", "Ինքնուղղում", "Autokorrektur"],
        "Звук клавиш": ["Key sounds", "Ստեղների ձայնը", "Tastentöne"],
        "Предпросмотр буфера": ["Clipboard preview", "Պատճենված տեքստի նախադիտում", "Zwischenablage-Vorschau"],
        "Для оценки обучения рекомендуем 10 дней использования. Отключить его можно в любой момент.": ["Try learning for 10 days to evaluate it. You can turn it off at any time.", "Ուսուցումը գնահատելու համար խորհուրդ ենք տալիս օգտագործել 10 օր։ Այն կարող եք անջատել ցանկացած պահի։", "Testen Sie das Lernen 10 Tage lang. Sie können es jederzeit deaktivieren."],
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
