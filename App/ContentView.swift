import SwiftUI
import UIKit

struct ContentView: View {
    @State private var practice = ""
    @StateObject private var historyStore = ClipboardStore()
    @State private var savedCopy = false
    @FocusState private var practicing: Bool
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Հայերեն").font(.system(size: 38, weight: .semibold))
                        Text(HKText.t("Армянская клавиатура с раскладкой по образцу. Работает без интернета и полного доступа."))
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 12)

                    VStack(alignment: .leading, spacing: 12) {
                        Label(HKText.t("Настройки клавиатуры"), systemImage: "slider.horizontal.3").font(.headline)
                        Text(HKText.t("Все настройки находятся на клавиатуре HayKeys. Выберите клавиатуру через 🌐 и нажмите ⚙ рядом с 123. Изменения сохраняются автоматически."))
                            .font(.subheadline).foregroundColor(.secondary)
                        Button { practicing = true } label: {
                            Label(HKText.t("Открыть клавиатуру"), systemImage: "keyboard").frame(maxWidth: .infinity)
                        }.buttonStyle(.bordered)
                    }
                    .padding(18).background(Color(.secondarySystemGroupedBackground)).cornerRadius(18)

                    explanationCard

                    NavigationLink {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 16) {
                                Text(HKText.t("Политика конфиденциальности")).font(.title2.bold())
                                if let raw = Bundle.main.object(forInfoDictionaryKey: "HayKeysPrivacyURL") as? String, let url = URL(string: raw), url.scheme == "https" {
                                    Link(HKText.t("Политика на сайте"), destination: url)
                                }
                                Text(HKText.t("HayKeys не отправляет набранный текст или содержимое буфера на сервер. Добровольное обучение хранит локальные счётчики слов и сочетаний. Его можно отключить и удалить личный словарь в настройках клавиатуры. Предпросмотр буфера требует полного доступа и разрешения iOS. История сохраняет только явно добавленный текст; записи можно удалить отдельно или очистить историю. Обычный ввод работает без полного доступа. Данные хранятся до удаления пользователем или удаления приложения. Рекламы, отслеживания и аналитики нет."))
                            }.padding(20)
                        }.navigationTitle(HKText.t("Конфиденциальность"))
                    } label: {
                        Label(HKText.t("Конфиденциальность"), systemImage: "hand.raised")
                    }

                    NavigationLink {
                        SourcesView()
                    } label: {
                        Label(HKText.t("Источники и лицензии"), systemImage: "book")
                    }


                    VStack(alignment: .leading, spacing: 10) {
                        Text(HKText.t("Попробуйте написать")).font(.headline)
                        Text(HKText.t("Например") + ": Բարև, շնորհակալություն։")
                            .font(.subheadline).foregroundColor(.secondary)
                        TextEditor(text: $practice)
                            .font(.system(size: 24))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(false)
                            .focused($practicing)
                            .frame(height: 170)
                            .padding(6)
                            .background(Color(.secondarySystemGroupedBackground))
                            .cornerRadius(12)
                            .accessibilityLabel(HKText.t("Поле для проверки армянской клавиатуры"))
                        HStack {
                            Button(HKText.t("Очистить")) { practice = "" }
                            Spacer()
                            Button(HKText.t("Скрыть клавиатуру")) { practicing = false }
                        }
                        .font(.subheadline)
                        Button(HKText.t("Копировать и сохранить весь текст")) {
                            historyStore.add([practice])
                            if historyStore.error == nil {
                                UIPasteboard.general.string = practice
                                savedCopy = true
                            }
                        }
                        .disabled(practice.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        if let error = historyStore.error { Text(error).font(.footnote).foregroundColor(.red) }
                    }

                    NavigationLink {
                        ClipboardHistoryView(store: historyStore)
                    } label: {
                        Label(HKText.t("История буфера · до 100 текстов"), systemImage: "doc.on.clipboard")
                            .font(.headline)
                    }
                    .padding(18).background(Color(.secondarySystemGroupedBackground)).cornerRadius(18)

                    VStack(alignment: .leading, spacing: 16) {
                        Text(HKText.t("Подключить клавиатуру")).font(.headline)
                        step(1, "Откройте настройки iPhone", "Основные → Клавиатура → Клавиатуры → Новые клавиатуры.")
                        step(2, "Добавьте HayKeys", "В разделе сторонних клавиатур выберите Հայերեն — HayKeys. Для необязательного предпросмотра буфера включите «Полный доступ» и предпросмотр в настройках HayKeys; обычный ввод работает без него.")
                        step(3, "Выберите её при вводе", "Нажмите поле ниже. Удерживайте 🌐 и выберите Հայերեն — HayKeys.")
                        Button(HKText.t("Открыть настройки приложения")) {
                            practicing = false
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                        .buttonStyle(.bordered)
                        Text(HKText.t("Кнопка открывает настройки приложения. Если пункта «Клавиатуры» там нет, пройдите по пути из шага 1."))
                            .font(.footnote).foregroundColor(.secondary)
                    }
                    .padding(18).background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(18)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(HKText.t("Управление")).font(.headline)
                        Text(HKText.t("⇧ — одна заглавная буква; два быстрых нажатия — Caps Lock. Удерживайте ⌫ для удаления. Удерживайте пробел и двигайте палец, чтобы перемещать курсор."))
                        Text(HKText.t("«և» находится в верхнем ряду на месте дефиса. Кнопка 123 открывает цифры в три ряда; #+= — символы (удерживайте отдельные символы для дополнительных вариантов); ԱԲԳ возвращает буквы. При вводе армянского слова сверху появляются подсказки. Нажмите ⚙, чтобы отдельно отключить подсказки, правописание или автокоррекцию. Автокоррекция исправляет однозначные опечатки при пробеле или вводе новой строки."))
                        Text(HKText.t("Удержание «ե» вводит «և», а удержание «ւ» вводит «ու». Дефис доступен на странице цифр."))
                        Text(HKText.t("Чтобы скрыть клавиатуру, удерживайте клавишу ввода. Надпись «Հայերեն» перенесена на пробел, дополнительной нижней полосы нет."))
                        Text(HKText.t("В полях паролей и некоторых приложениях iOS показывает системную клавиатуру. Для диктовки переключитесь на системную клавиатуру через 🌐."))
                    }
                    .font(.subheadline)

                    Text(HKText.t("Версия") + " \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—")")
                        .font(.footnote).foregroundColor(.secondary)
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("HayKeys")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.never)
        }
        .alert(HKText.t("Текст скопирован и сохранён в историю"), isPresented: $savedCopy) {
            Button(HKText.t("ОК"), role: .cancel) {}
        }
        .navigationViewStyle(.stack)
        .tint(Color(red: 0.35, green: 0.29, blue: 0.78))
    }

    private struct DictionaryStats: Decodable { let words: Int; let sequences: Int }
    private var dictionaryStats: DictionaryStats? {
        guard let url = Bundle.main.url(forResource: "ArmenianDictionaryStats", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(DictionaryStats.self, from: data)
    }
    private func stat(_ value: Int, _ title: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value.formatted()).font(.title2.weight(.semibold)).monospacedDigit()
            Text(HKText.t(title)).font(.caption).foregroundColor(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private var explanationCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(HKText.t("Как работает HayKeys"), systemImage: "sparkle.magnifyingglass").font(.headline)
            feature("Подсказки в контексте", "Введите несколько букв или завершите слово пробелом. HayKeys предлагает до трёх вариантов, учитывая до трёх предыдущих слов и частоту сочетаний.", "text.bubble")
            feature("Ваш стиль общения", "Слова, завершённые при наборе через HayKeys, и выбранные подсказки учитываются локально. После десяти использований слово получает дополнительный приоритет в подходящем контексте, а не во всех подсказках подряд.", "brain.head.profile")
            feature("Словарь и автокоррекция", "Встроенный словарь и языковые корпуса помогают продолжать фразы и находить опечатки. Автокоррекция заменяет только достаточно уверенные варианты при завершении слова. Неоднозначные варианты можно выбрать вручную.", "text.book.closed")
            if let stats = dictionaryStats {
                HStack(alignment: .top, spacing: 16) {
                    stat(stats.words, "Словоформы во внешней базе")
                    stat(stats.sequences, "Сочетания слов в языковом корпусе")
                }
                .padding(12).background(Color(.tertiarySystemGroupedBackground)).cornerRadius(12)
            }
            feature("Локальная обработка", "Подсказки работают без интернета. Личное обучение хранит счётчики слов и коротких сочетаний на устройстве, не отправляет сообщения на сервер. Обучение можно выключить, а личный словарь очистить в настройках клавиатуры.", "lock.shield")
            feature("Буфер обмена", "Когда доступ разрешён и в буфере есть текст, над клавишами появляется предпросмотр. Нажмите на него для вставки полного текста. Полный доступ требуется только для функций, которым он необходим, а обычный набор работает без него.", "doc.on.clipboard")
            Text(HKText.t("История буфера сохраняет только тексты, которые вы сами добавили в неё.")).font(.footnote).foregroundColor(.secondary)
        }
        .padding(18).background(Color(.secondarySystemGroupedBackground)).cornerRadius(18)
    }

    private func feature(_ title: String, _ detail: String, _ symbol: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol).foregroundColor(.accentColor).frame(width: 24)
            VStack(alignment: .leading, spacing: 4) {
                Text(HKText.t(title)).font(.subheadline.weight(.semibold))
                Text(HKText.t(detail)).font(.subheadline).foregroundColor(.secondary)
            }
        }
    }

    private func step(_ number: Int, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.subheadline.weight(.semibold))
                .frame(width: 26, height: 26)
                .background(Color.accentColor.opacity(0.12)).clipShape(Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(HKText.t(title)).font(.subheadline.weight(.semibold))
                Text(HKText.t(detail)).font(.subheadline).foregroundColor(.secondary)
            }
        }
    }
}

/// This store belongs to the containing app, not the keyboard extension.
final class ClipboardStore: ObservableObject {
    @Published private(set) var history = ClipboardHistory()
    @Published var error: String?
    private var fileURL: URL?
    private var readable = true

    init() {
        do {
            let directory = try FileManager.default.url(
                for: .applicationSupportDirectory, in: .userDomainMask,
                appropriateFor: nil, create: true
            ).appendingPathComponent("HayKeys", isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let url = directory.appendingPathComponent("clipboard.json")
            fileURL = url
            if FileManager.default.fileExists(atPath: url.path) {
                let saved = try JSONDecoder().decode(ClipboardHistory.self, from: Data(contentsOf: url))
                // Normalize old or oversized files without changing their ordering.
                history = ClipboardHistory.normalized(from: saved)
            }
        } catch {
            readable = false
            self.error = HKText.t("Не удалось открыть историю. Существующий файл не перезаписан:") + " \(error.localizedDescription)"
        }
    }

    func add(_ values: [String]) {
        var updated = history
        for value in values { updated.add(value) }
        save(updated)
    }

    func remove(_ id: UUID) {
        var updated = history
        updated.remove(id: id)
        save(updated)
    }

    func setPinned(_ pinned: Bool, id: UUID) {
        var updated = history
        guard updated.setPinned(pinned, id: id) else {
            error = String(format: HKText.t("Можно закрепить не больше %d записей. Сначала открепите одну из них."), ClipboardHistory.pinnedLimit)
            return
        }
        save(updated)
    }

    func clear() {
        save(ClipboardHistory(), replacingUnreadable: true)
    }

    private func save(_ updated: ClipboardHistory, replacingUnreadable: Bool = false) {
        guard readable || replacingUnreadable else {
            error = HKText.t("История недоступна. Чтобы начать заново, используйте «Удалить всю историю».")
            return
        }
        guard let fileURL else {
            error = HKText.t("Папка истории недоступна. Попробуйте перезапустить HayKeys.")
            return
        }
        do {
            let data = try JSONEncoder().encode(updated)
            try data.write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            try? FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: fileURL.deletingLastPathComponent().path)
            var resourceURL = fileURL
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try resourceURL.setResourceValues(values)
            history = updated
            readable = true
            error = nil
        } catch {
            self.error = HKText.t("Не удалось сохранить историю:") + " \(error.localizedDescription)"
        }
    }
}

struct ClipboardHistoryView: View {
    @ObservedObject var store: ClipboardStore
    @State private var confirmClear = false
    @State private var copied = false
    @State private var searchQuery = ""

    private var searchTerm: String {
        searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var searchResults: [ClipboardEntry] {
        let term = searchTerm
        guard !term.isEmpty else { return store.history.entries }
        return store.history.entries.filter { $0.text.localizedStandardContains(term) }
    }

    var body: some View {
        let visibleEntries = searchResults
        return List {
            Section {
                PasteButton(payloadType: String.self) { strings in store.add(strings) }
                    .labelStyle(.titleAndIcon)
                Text(HKText.t("Вставить в историю: скопируйте текст в любом приложении, откройте этот экран и нажмите кнопку выше. Хранятся последние 100 разных текстов; повтор перемещается в начало."))
                    .font(.footnote).foregroundColor(.secondary)
                Text(HKText.t("Закрепите до 10 важных записей кнопкой с булавкой. Они останутся в истории, даже когда добавятся новые тексты."))
                    .font(.footnote).foregroundColor(.secondary)
                Text(HKText.t("Автоматического перехвата копирования в других приложениях нет. Здесь сохраняются только тексты, которые вы сами добавили. Изображения и файлы не сохраняются."))
                    .font(.footnote).foregroundColor(.secondary)
                Text(searchTerm.isEmpty
                     ? "\(store.history.entries.count) / 100 · \(HKText.t("закреплено")) \(store.history.pinnedCount) / 10"
                     : "\(HKText.t("Найдено")): \(visibleEntries.count) / \(store.history.entries.count)")
                    .font(.caption).foregroundColor(.secondary)
            }
            if let error = store.error {
                Section { Text(error).foregroundColor(.red) }
            }
            if store.history.entries.isEmpty {
                Section { Text(HKText.t("История пуста")).foregroundColor(.secondary) }
            } else if visibleEntries.isEmpty {
                Section {
                    Text(HKText.t("Ничего не найдено")).foregroundColor(.secondary)
                    Button(HKText.t("Сбросить поиск")) { searchQuery = "" }
                }
            }
            ForEach(visibleEntries) { entry in
                Section {
                    if entry.isPinned {
                        Label(HKText.t("Закреплено"), systemImage: "pin.fill")
                            .font(.caption).foregroundColor(.secondary)
                    }
                    Text(entry.text).textSelection(.enabled)
                    HStack {
                        Text(entry.date, style: .date).font(.caption).foregroundColor(.secondary)
                        Spacer()
                        Button {
                            store.setPinned(!entry.isPinned, id: entry.id)
                        } label: {
                            Image(systemName: entry.isPinned ? "pin.slash" : "pin")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(HKText.t(entry.isPinned ? "Открепить запись" : "Закрепить запись"))
                        .accessibilityHint(HKText.t("Закреплённые записи не удаляются автоматически при добавлении новых"))
                        Button {
                            UIPasteboard.general.string = entry.text
                            copied = true
                        } label: { Label(HKText.t("Копировать"), systemImage: "doc.on.doc") }
                        .buttonStyle(.borderless)
                        Button(role: .destructive) { store.remove(entry.id) } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(HKText.t("Удалить запись"))
                    }
                }
            }
            Section {
                Button(HKText.t("Удалить всю историю"), role: .destructive) { confirmClear = true }
                    .disabled(store.history.entries.isEmpty && store.error == nil)
                Text(HKText.t("Записи хранятся в приложении на этом iPhone и не отправляются в сеть. История не включается в резервную копию; удаление приложения удалит её."))
                    .font(.footnote).foregroundColor(.secondary)
            }
        }
        .navigationTitle(HKText.t("История буфера"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $searchQuery,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: HKText.t("Найти сохранённый текст")
        )
        .alert(HKText.t("Скопировано"), isPresented: $copied) { Button(HKText.t("ОК"), role: .cancel) {} }
        .confirmationDialog(HKText.t("Удалить всю историю, включая закреплённые записи?"), isPresented: $confirmClear, titleVisibility: .visible) {
            Button(HKText.t("Удалить"), role: .destructive) { store.clear() }
        }
    }
}

/// Attribution for the bundled language data. CC BY-SA 4.0 requires the authors, a link to the
/// license and a note about changes. Full license files are inside the keyboard extension.
struct SourcesView: View {
    private struct Source: Identifiable {
        let id: String
        let authors: String
        let page: String
        let license: String
        let licensePage: String
    }
    private let sources = [
        Source(id: "UD Armenian-ArmTDP",
               authors: "ArmTDP team led by Marat M. Yavrumyan, Yerevan State University, and contributors",
               page: "https://github.com/UniversalDependencies/UD_Armenian-ArmTDP",
               license: "CC BY-SA 4.0", licensePage: "https://creativecommons.org/licenses/by-sa/4.0/"),
        Source(id: "UD Armenian-BSUT",
               authors: "ArmTDP team led by Marat M. Yavrumyan, V. Brusov State University, Yerevan, and contributors",
               page: "https://github.com/UniversalDependencies/UD_Armenian-BSUT",
               license: "CC BY-SA 4.0", licensePage: "https://creativecommons.org/licenses/by-sa/4.0/"),
        Source(id: "Keyman Armenian lexical model", authors: "Copyright (c) 2022 Dotland",
               page: "https://github.com/dotland/lexical-model-hy",
               license: "MIT", licensePage: "https://github.com/dotland/lexical-model-hy/blob/main/LICENSE"),
        Source(id: "Hyspell", authors: "Hyspell contributors",
               page: "https://github.com/martakert/hyspell",
               license: "CC0 1.0", licensePage: "https://creativecommons.org/publicdomain/zero/1.0/")
    ]

    var body: some View {
        List {
            Section {
                Text(HKText.t("Подсказки и правописание используют открытые языковые данные. Спасибо их авторам."))
                Text(HKText.t("HayKeys изменил данные: из предложений корпусов извлечены словоформы и частоты сочетаний слов, словари нормализованы и объединены. Данные, полученные из ArmTDP и BSUT, распространяются по лицензии CC BY-SA 4.0."))
            }
            .font(.subheadline)
            ForEach(sources) { source in
                Section {
                    Text(source.id).font(.headline)
                    Text(source.authors).font(.subheadline).foregroundColor(.secondary)
                    if let page = URL(string: source.page) {
                        Link(HKText.t("Источник"), destination: page)
                    }
                    if let page = URL(string: source.licensePage) {
                        Link(HKText.t("Лицензия") + ": " + source.license, destination: page)
                    }
                }
            }
        }
        .navigationTitle(HKText.t("Источники и лицензии"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
