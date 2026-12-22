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
    /// Digits and symbols have larger keys than letters. Landscape keys are too low for more than one point.
    func symbolPoints(narrow: Bool, landscape: Bool) -> Double {
        points(narrow: narrow, landscape: landscape) + (landscape ? 1 : 3)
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

    static let sharedDefaults: UserDefaults? = {
        #if os(iOS)
        guard let id = Bundle.main.object(forInfoDictionaryKey: groupKey) as? String,
              id.hasPrefix("group."), FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id) != nil else { return nil }
        return UserDefaults(suiteName: id)
        #else
        return nil
        #endif
    }()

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
        "Заглавные буквы": ["Shift", "Մեծատառեր", "Großbuchstaben"],
        "Двойное нажатие включает Caps Lock": ["Double-tap to turn on Caps Lock", "Կրկնակի հպումը միացնում է Caps Lock-ը", "Doppeltippen aktiviert die Feststelltaste"],
        "Символы": ["Symbols", "Նշաններ", "Symbole"],
        "Цифры": ["Numbers", "Թվեր", "Zahlen"],
        "Цифры и символы": ["Numbers and symbols", "Թվեր և նշաններ", "Zahlen und Symbole"],
        "Армянские буквы": ["Armenian letters", "Հայերեն տառեր", "Armenische Buchstaben"],
        "Удерживайте": ["Hold", "Պահեք սեղմած", "Halten"],
        "Удалить": ["Delete", "Ջնջել", "Löschen"],
        "Удерживайте для удаления с постепенным ускорением": ["Hold to keep deleting with increasing speed", "Պահեք սեղմած՝ աստիճանաբար արագացող ջնջման համար", "Halten, um fortlaufend und immer schneller zu löschen"],
        "Пробел": ["Space", "Բացատ", "Leertaste"],
        "Двойное нажатие после армянского слова вводит վերջակետ։; удерживайте и двигайте палец для перемещения курсора": ["Double-tap after an Armenian word to insert a full stop (։). Hold and slide to move the cursor.", "Հայերեն բառից հետո կրկնակի հպումը դնում է վերջակետ (։)։ Պահեք սեղմած և սահեցրեք մատը՝ նշորդը տեղափոխելու համար։", "Nach einem armenischen Wort doppeltippen, um einen Punkt (։) einzufügen. Halten und ziehen, um den Cursor zu bewegen."],
        "Ввод": ["Return", "Մուտք", "Eingabe"],
        "Удерживайте, чтобы скрыть клавиатуру": ["Hold to hide the keyboard", "Պահեք սեղմած՝ ստեղնաշարը թաքցնելու համար", "Halten, um die Tastatur auszublenden"],
        "Сменить клавиатуру": ["Next keyboard", "Փոխել ստեղնաշարը", "Nächste Tastatur"],
        "Удерживайте, чтобы открыть список клавиатур": ["Hold to show the list of keyboards", "Պահեք սեղմած՝ ստեղնաշարերի ցանկը բացելու համար", "Halten, um die Liste der Tastaturen zu öffnen"],
        "Одна заглавная буква": ["One capital letter", "Մեկ մեծատառ", "Ein Großbuchstabe"],
        "Строчные буквы": ["Lowercase letters", "Փոքրատառեր", "Kleinbuchstaben"],
        "Армянская клавиатура с раскладкой по образцу. Работает без интернета и полного доступа.": ["Armenian keyboard with a reference-based layout. Works without the internet and without Full Access.", "Հայերեն ստեղնաշար՝ նմուշին համապատասխան դասավորությամբ։ Աշխատում է առանց ինտերնետի և ամբողջական հասանելիության։", "Armenische Tastatur mit einem Layout nach Vorlage. Funktioniert ohne Internet und ohne Vollzugriff."],
        "Политика конфиденциальности": ["Privacy policy", "Գաղտնիության քաղաքականություն", "Datenschutzerklärung"],
        "Политика на сайте": ["Online privacy policy", "Քաղաքականությունը կայքում", "Datenschutzerklärung im Web"],
        "Конфиденциальность": ["Privacy", "Գաղտնիություն", "Datenschutz"],
        "Попробуйте написать": ["Try typing", "Փորձեք գրել", "Probieren Sie es aus"],
        "Например": ["For example", "Օրինակ", "Zum Beispiel"],
        "Поле для проверки армянской клавиатуры": ["Field for testing the Armenian keyboard", "Հայերեն ստեղնաշարը փորձելու դաշտ", "Feld zum Testen der armenischen Tastatur"],
        "Очистить": ["Clear", "Մաքրել", "Leeren"],
        "Скрыть клавиатуру": ["Hide keyboard", "Թաքցնել ստեղնաշարը", "Tastatur ausblenden"],
        "Копировать и сохранить весь текст": ["Copy and save all text", "Պատճենել և պահել ամբողջ տեքստը", "Gesamten Text kopieren und sichern"],
        "История буфера · до 100 текстов": ["Clipboard history · up to 100 texts", "Բուֆերի պատմություն · մինչև 100 տեքստ", "Zwischenablage-Verlauf · bis zu 100 Texte"],
        "Подключить клавиатуру": ["Add the keyboard", "Միացնել ստեղնաշարը", "Tastatur hinzufügen"],
        "Откройте настройки iPhone": ["Open iPhone Settings", "Բացեք iPhone-ի կարգավորումները", "iPhone-Einstellungen öffnen"],
        "Основные → Клавиатура → Клавиатуры → Новые клавиатуры.": ["General → Keyboard → Keyboards → Add New Keyboard.", "General → Keyboard → Keyboards → Add New Keyboard (Основные → Клавиатура → Клавиатуры → Новые клавиатуры)։", "Allgemein → Tastatur → Tastaturen → Tastatur hinzufügen."],
        "Добавьте HayKeys": ["Add HayKeys", "Ավելացրեք HayKeys-ը", "HayKeys hinzufügen"],
        "В разделе сторонних клавиатур выберите Հայերեն — HayKeys. Для необязательного предпросмотра буфера включите «Полный доступ» и предпросмотр в настройках HayKeys; обычный ввод работает без него.": ["Under third-party keyboards, choose Հայերեն — HayKeys. The optional clipboard preview needs Allow Full Access and the preview switch in HayKeys settings; ordinary typing works without them.", "Երրորդ կողմի ստեղնաշարերի բաժնում ընտրեք Հայերեն — HayKeys։ Բուֆերի ոչ պարտադիր նախադիտման համար միացրեք ամբողջական հասանելիությունը (Allow Full Access) և նախադիտումը HayKeys-ի կարգավորումներում. սովորական մուտքագրումն աշխատում է առանց դրանց։", "Wählen Sie unter den Tastaturen anderer Anbieter Հայերեն — HayKeys. Für die optionale Zwischenablage-Vorschau aktivieren Sie den Vollzugriff und die Vorschau in den HayKeys-Einstellungen; normales Tippen funktioniert auch ohne."],
        "Выберите её при вводе": ["Choose it while typing", "Ընտրեք այն գրելիս", "Beim Tippen auswählen"],
        "Нажмите поле ниже. Удерживайте 🌐 и выберите Հայերեն — HayKeys.": ["Tap the text field on this screen. Hold 🌐 and choose Հայերեն — HayKeys.", "Հպեք այս էկրանի տեքստային դաշտին։ Պահեք սեղմած 🌐 կոճակը և ընտրեք Հայերեն — HayKeys։", "Tippen Sie auf das Textfeld auf diesem Bildschirm. Halten Sie 🌐 gedrückt und wählen Sie Հայերեն — HayKeys."],
        "Открыть настройки приложения": ["Open app settings", "Բացել հավելվածի կարգավորումները", "App-Einstellungen öffnen"],
        "Кнопка открывает настройки приложения. Если пункта «Клавиатуры» там нет, пройдите по пути из шага 1.": ["The button opens the settings of this app. If there is no Keyboards item there, follow the path in step 1.", "Կոճակը բացում է հավելվածի կարգավորումները։ Եթե այնտեղ «Keyboards» («Клавиатуры») կետը չկա, հետևեք 1-ին քայլի ուղուն։", "Die Taste öffnet die Einstellungen der App. Falls dort „Tastaturen“ fehlt, folgen Sie dem Pfad aus Schritt 1."],
        "Управление": ["Controls", "Կառավարում", "Bedienung"],
        "⇧ — одна заглавная буква; два быстрых нажатия — Caps Lock. Удерживайте ⌫ для удаления. Удерживайте пробел и двигайте палец, чтобы перемещать курсор.": ["⇧ types one capital letter; tap it twice quickly for Caps Lock. Hold ⌫ to keep deleting. Hold Space and slide your finger to move the cursor.", "⇧-ը մուտքագրում է մեկ մեծատառ, իսկ երկու արագ հպումը միացնում է Caps Lock-ը։ Ջնջելու համար պահեք սեղմած ⌫ կոճակը։ Նշորդը տեղափոխելու համար պահեք սեղմած բացատը և սահեցրեք մատը։", "⇧ schreibt einen Großbuchstaben; zweimal schnell tippen aktiviert die Feststelltaste. Halten Sie ⌫ gedrückt, um fortlaufend zu löschen. Halten Sie die Leertaste gedrückt und ziehen Sie, um den Cursor zu bewegen."],
        "«և» находится в верхнем ряду на месте дефиса. Кнопка 123 открывает цифры в три ряда; #+= — символы (удерживайте отдельные символы для дополнительных вариантов); ԱԲԳ возвращает буквы. При вводе армянского слова сверху появляются подсказки. Нажмите ⚙, чтобы отдельно отключить подсказки, правописание или автокоррекцию. Автокоррекция исправляет однозначные опечатки при пробеле или вводе новой строки.": ["“և” is in the top row in place of the hyphen. The 123 key opens three rows of numbers; #+= opens symbols (hold some symbols for more options); ԱԲԳ returns to letters. Suggestions appear above the keys while you type an Armenian word. Tap ⚙ to turn off suggestions, spell check or autocorrection separately. Autocorrection fixes unambiguous typos when you tap Space or Return.", "«և»-ը վերին շարքում է՝ գծիկի տեղում։ 123 կոճակը բացում է թվերի երեք շարք, #+=-ը՝ նշանները (որոշ նշաններ պահեք սեղմած՝ լրացուցիչ տարբերակների համար), իսկ ԱԲԳ-ն վերադարձնում է տառերը։ Հայերեն բառ գրելիս վերևում հայտնվում են հուշումներ։ Սեղմեք ⚙՝ հուշումները, ուղղագրությունը կամ ինքնուղղումն առանձին անջատելու համար։ Ինքնուղղումը շտկում է միանշանակ վրիպակները բացատ կամ նոր տող մուտքագրելիս։", "„և“ liegt in der obersten Reihe anstelle des Bindestrichs. 123 öffnet drei Reihen mit Zahlen, #+= die Symbole (einige Symbole für weitere Varianten gedrückt halten), ԱԲԳ führt zurück zu den Buchstaben. Beim Schreiben eines armenischen Wortes erscheinen oben Vorschläge. Mit ⚙ lassen sich Vorschläge, Rechtschreibung und Autokorrektur einzeln ausschalten. Die Autokorrektur behebt eindeutige Tippfehler beim Leerzeichen oder Zeilenumbruch."],
        "Удержание «ե» вводит «և», а удержание «ւ» вводит «ու». Дефис доступен на странице цифр.": ["Hold “ե” to type “և” and hold “ւ” to type “ու”. The hyphen is on the numbers page.", "«ե»-ն սեղմած պահելը մուտքագրում է «և», իսկ «ւ»-ն՝ «ու»։ Գծիկը թվերի էջում է։", "„ե“ gedrückt halten schreibt „և“, „ւ“ gedrückt halten schreibt „ու“. Der Bindestrich befindet sich auf der Zahlenseite."],
        "Чтобы скрыть клавиатуру, удерживайте клавишу ввода. Надпись «Հայերեն» перенесена на пробел, дополнительной нижней полосы нет.": ["Hold the Return key to hide the keyboard. The “Հայերեն” label is on the Space key, so there is no extra bottom bar.", "Ստեղնաշարը թաքցնելու համար պահեք սեղմած մուտքի ստեղնը։ «Հայերեն» գրությունը բացատի վրա է, ներքևի լրացուցիչ գոտի չկա։", "Halten Sie die Eingabetaste gedrückt, um die Tastatur auszublenden. Die Beschriftung „Հայերեն“ steht auf der Leertaste, eine zusätzliche untere Leiste gibt es nicht."],
        "В полях паролей и некоторых приложениях iOS показывает системную клавиатуру. Для диктовки переключитесь на системную клавиатуру через 🌐.": ["In password fields and some apps, iOS shows the system keyboard. For dictation, switch to the system keyboard with 🌐.", "Գաղտնաբառերի դաշտերում և որոշ հավելվածներում iOS-ը ցույց է տալիս համակարգային ստեղնաշարը։ Թելադրման համար 🌐 կոճակով անցեք համակարգային ստեղնաշարին։", "In Passwortfeldern und manchen Apps zeigt iOS die Systemtastatur. Zum Diktieren wechseln Sie mit 🌐 zur Systemtastatur."],
        "Версия": ["Version", "Տարբերակ", "Version"],
        "Текст скопирован и сохранён в историю": ["Text copied and saved to history", "Տեքստը պատճենվեց և պահվեց պատմության մեջ", "Text kopiert und im Verlauf gesichert"],
        "ОК": ["OK", "OK", "OK"],
        "Не удалось открыть историю. Существующий файл не перезаписан:": ["Could not open the history. The existing file was not overwritten:", "Չհաջողվեց բացել պատմությունը։ Առկա ֆայլը չի վերագրվել.", "Der Verlauf konnte nicht geöffnet werden. Die vorhandene Datei wurde nicht überschrieben:"],
        "Можно закрепить не больше %d записей. Сначала открепите одну из них.": ["You can pin up to %d entries. Unpin one of them first.", "Կարելի է ամրացնել առավելագույնը %d գրառում։ Նախ ապամրացրեք դրանցից մեկը։", "Sie können höchstens %d Einträge anheften. Lösen Sie zuerst einen davon."],
        "История недоступна. Чтобы начать заново, используйте «Удалить всю историю».": ["The history is unavailable. To start again, use “Delete all history”.", "Պատմությունն անհասանելի է։ Նորից սկսելու համար օգտագործեք «Ջնջել ամբողջ պատմությունը»։", "Der Verlauf ist nicht verfügbar. Um neu zu beginnen, verwenden Sie „Gesamten Verlauf löschen“."],
        "Папка истории недоступна. Попробуйте перезапустить HayKeys.": ["The history folder is unavailable. Try restarting HayKeys.", "Պատմության պանակն անհասանելի է։ Փորձեք վերագործարկել HayKeys-ը։", "Der Verlaufsordner ist nicht verfügbar. Starten Sie HayKeys neu."],
        "Не удалось сохранить историю:": ["Could not save the history:", "Չհաջողվեց պահել պատմությունը.", "Der Verlauf konnte nicht gesichert werden:"],
        "Вставить в историю: скопируйте текст в любом приложении, откройте этот экран и нажмите кнопку выше. Хранятся последние 100 разных текстов; повтор перемещается в начало.": ["To add to the history, copy text in any app, open this screen and tap the button above. The last 100 different texts are kept; a repeated text moves to the top.", "Պատմության մեջ ավելացնելու համար պատճենեք տեքստը ցանկացած հավելվածում, բացեք այս էկրանը և սեղմեք վերևի կոճակը։ Պահվում են վերջին 100 տարբեր տեքստերը. կրկնվող տեքստը տեղափոխվում է սկիզբ։", "Um Text hinzuzufügen, kopieren Sie ihn in einer beliebigen App, öffnen Sie diesen Bildschirm und tippen Sie oben auf die Taste. Die letzten 100 verschiedenen Texte bleiben erhalten; ein wiederholter Text rückt nach oben."],
        "Закрепите до 10 важных записей кнопкой с булавкой. Они останутся в истории, даже когда добавятся новые тексты.": ["Pin up to 10 important entries with the pin button. They stay in the history even when new texts are added.", "Քորոցի կոճակով ամրացրեք մինչև 10 կարևոր գրառում։ Դրանք կմնան պատմության մեջ նաև նոր տեքստեր ավելացնելիս։", "Heften Sie bis zu 10 wichtige Einträge mit der Stecknadel an. Sie bleiben im Verlauf, auch wenn neue Texte hinzukommen."],
        "Автоматического перехвата копирования в других приложениях нет. Здесь сохраняются только тексты, которые вы сами добавили. Изображения и файлы не сохраняются.": ["HayKeys does not capture what you copy in other apps. Only texts you add yourself are stored here. Images and files are not stored.", "HayKeys-ը ինքնաբերաբար չի պահում այլ հավելվածներում պատճենվածը։ Այստեղ պահվում են միայն ձեր ավելացրած տեքստերը։ Պատկերներ և ֆայլեր չեն պահվում։", "HayKeys zeichnet nicht auf, was Sie in anderen Apps kopieren. Hier werden nur Texte gespeichert, die Sie selbst hinzufügen. Bilder und Dateien werden nicht gespeichert."],
        "закреплено": ["pinned", "ամրացված", "angeheftet"],
        "Найдено": ["Found", "Գտնվել է", "Gefunden"],
        "История пуста": ["The history is empty", "Պատմությունը դատարկ է", "Der Verlauf ist leer"],
        "Ничего не найдено": ["Nothing found", "Ոչինչ չի գտնվել", "Nichts gefunden"],
        "Сбросить поиск": ["Reset search", "Մաքրել որոնումը", "Suche zurücksetzen"],
        "Закреплено": ["Pinned", "Ամրացված", "Angeheftet"],
        "Открепить запись": ["Unpin entry", "Ապամրացնել գրառումը", "Eintrag lösen"],
        "Закрепить запись": ["Pin entry", "Ամրացնել գրառումը", "Eintrag anheften"],
        "Закреплённые записи не удаляются автоматически при добавлении новых": ["Pinned entries are not removed automatically when new ones are added", "Ամրացված գրառումներն ինքնաբերաբար չեն ջնջվում նորերն ավելացնելիս", "Angeheftete Einträge werden beim Hinzufügen neuer nicht automatisch entfernt"],
        "Копировать": ["Copy", "Պատճենել", "Kopieren"],
        "Удалить запись": ["Delete entry", "Ջնջել գրառումը", "Eintrag löschen"],
        "Удалить всю историю": ["Delete all history", "Ջնջել ամբողջ պատմությունը", "Gesamten Verlauf löschen"],
        "Записи хранятся в приложении на этом iPhone и не отправляются в сеть. История не включается в резервную копию; удаление приложения удалит её.": ["Entries are stored in the app on this iPhone and are never sent over the network. The history is not included in backups; removing the app deletes it.", "Գրառումները պահվում են այս iPhone-ի հավելվածում և ցանց չեն ուղարկվում։ Պատմությունը չի ներառվում պահուստային պատճենում. հավելվածը հեռացնելիս այն կջնջվի։", "Die Einträge werden in der App auf diesem iPhone gespeichert und nicht übertragen. Der Verlauf ist nicht im Backup enthalten; beim Entfernen der App wird er gelöscht."],
        "История буфера": ["Clipboard history", "Բուֆերի պատմություն", "Zwischenablage-Verlauf"],
        "Найти сохранённый текст": ["Search saved text", "Որոնել պահված տեքստը", "Gesicherten Text suchen"],
        "Скопировано": ["Copied", "Պատճենված է", "Kopiert"],
        "Удалить всю историю, включая закреплённые записи?": ["Delete all history, including pinned entries?", "Ջնջե՞լ ամբողջ պատմությունը՝ ներառյալ ամրացված գրառումները", "Gesamten Verlauf einschließlich angehefteter Einträge löschen?"],
        "Источники и лицензии": ["Sources and licenses", "Աղբյուրներ և լիցենզիաներ", "Quellen und Lizenzen"],
        "Источник": ["Source", "Աղբյուր", "Quelle"],
        "Лицензия": ["License", "Լիցենզիա", "Lizenz"],
        "Подсказки и правописание используют открытые языковые данные. Спасибо их авторам.": ["Suggestions and spell check use open language data. Thanks to its authors.", "Հուշումները և ուղղագրությունն օգտագործում են բաց լեզվական տվյալներ։ Շնորհակալություն հեղինակներին։", "Vorschläge und Rechtschreibung verwenden offene Sprachdaten. Danke an die Autoren."],
        "HayKeys изменил данные: из предложений корпусов извлечены словоформы и частоты сочетаний слов, словари нормализованы и объединены. Данные, полученные из ArmTDP и BSUT, распространяются по лицензии CC BY-SA 4.0.": ["HayKeys changed the data: word forms and word sequence counts were extracted from the corpus sentences, and the dictionaries were normalized and merged. Data derived from ArmTDP and BSUT is distributed under CC BY-SA 4.0.", "HayKeys-ը փոփոխել է տվյալները. կորպուսների նախադասություններից առանձնացվել են բառաձևերը և բառակապակցությունների հաճախականությունը, իսկ բառարանները նորմալացվել և միավորվել են։ ArmTDP-ից և BSUT-ից ստացված տվյալները տարածվում են CC BY-SA 4.0 լիցենզիայով։", "HayKeys hat die Daten geändert: Aus den Sätzen der Korpora wurden Wortformen und Häufigkeiten von Wortfolgen entnommen, die Wörterbücher wurden normalisiert und zusammengeführt. Von ArmTDP und BSUT abgeleitete Daten stehen unter der Lizenz CC BY-SA 4.0."],
        "HayKeys не отправляет набранный текст или содержимое буфера на сервер. Добровольное обучение хранит локальные счётчики слов и сочетаний. Его можно отключить и удалить личный словарь в настройках клавиатуры. Предпросмотр буфера требует полного доступа и разрешения iOS. История сохраняет только явно добавленный текст; записи можно удалить отдельно или очистить историю. Обычный ввод работает без полного доступа. Данные хранятся до удаления пользователем или удаления приложения. Рекламы, отслеживания и аналитики нет.": ["HayKeys does not transmit typed text or clipboard contents to a server. Optional personal learning stores word and phrase counts locally. It can be enabled or disabled in keyboard settings; clear the personal dictionary there to delete stored learning data. Optional clipboard preview reads the system clipboard only with Full Access and the applicable iOS permission. Clipboard history in the app stores text you explicitly save; delete individual entries or clear the history in the app. Ordinary typing does not require Full Access. Saved data stays until deleted or the app is removed. No advertising, tracking or analytics are implemented.", "HayKeys-ը մուտքագրված տեքստը և փոխանակման բուֆերի պարունակությունը սերվեր չի ուղարկում։ Կամավոր անհատական ուսուցումը բառերի և բառակապակցությունների հաշվիչները պահում է միայն սարքում։ Այն կարելի է միացնել կամ անջատել ստեղնաշարի կարգավորումներում. այնտեղ անձնական բառարանը մաքրելիս պահված տվյալները ջնջվում են։ Փոխանակման բուֆերի նախադիտումը կարդում է համակարգի բուֆերը միայն ամբողջական հասանելիության և iOS-ի համապատասխան թույլտվության դեպքում։ Հավելվածի բուֆերի պատմությունը պահում է միայն ձեր ավելացրած տեքստերը. գրառումները կարելի է ջնջել առանձին կամ մաքրել ամբողջ պատմությունը։ Սովորական մուտքագրումը չի պահանջում ամբողջական հասանելիություն։ Տվյալները պահվում են մինչև դրանց ջնջումը կամ հավելվածի հեռացումը։ Գովազդ, հետևում և վերլուծություն չկան։", "HayKeys überträgt weder eingegebenen Text noch den Inhalt der Zwischenablage an einen Server. Das optionale persönliche Lernen speichert Zähler für Wörter und Wortfolgen nur lokal. Es lässt sich in den Tastatureinstellungen ein- und ausschalten; wenn Sie dort das persönliche Wörterbuch löschen, werden die gespeicherten Lerndaten entfernt. Die optionale Zwischenablage-Vorschau liest die Zwischenablage nur mit Vollzugriff und der entsprechenden iOS-Erlaubnis. Der Verlauf in der App speichert nur Texte, die Sie ausdrücklich hinzufügen; Einträge können einzeln oder vollständig gelöscht werden. Normales Tippen erfordert keinen Vollzugriff. Gespeicherte Daten bleiben erhalten, bis Sie sie löschen oder die App entfernen. Es gibt keine Werbung, kein Tracking und keine Analyse."],
    ]
    // Reading the system languages is slow. iOS restarts the app and the keyboard when they change.
    private static let systemLanguage = language(for: Locale.preferredLanguages)
    static func t(_ russian: String, preferred: [String]? = nil) -> String {
        switch preferred.map({ language(for: $0) }) ?? systemLanguage {
        case "ru": return russian
        case "hy": return strings[russian]?[1] ?? russian
        case "de": return strings[russian]?[2] ?? russian
        default: return strings[russian]?[0] ?? russian
        }
    }
}
