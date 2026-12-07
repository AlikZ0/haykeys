import SwiftUI
import UIKit

struct ContentView: View {
    @State private var practice = ""
    @State private var preferences = KeyboardPreferences.load()
    @State private var transferReady = false
    @State private var transferFailed = false
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var historyStore = ClipboardStore()
    @State private var savedCopy = false
    @FocusState private var practicing: Bool
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Հայերեն").font(.system(size: 38, weight: .semibold))
                        Text("Армянская клавиатура с раскладкой по образцу. Работает без интернета и полного доступа.")
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 12)

                    VStack(alignment: .leading, spacing: 12) {
                        Label(HKText.t("Настройки клавиатуры"), systemImage: "slider.horizontal.3").font(.headline)
                        Toggle(HKText.t("Подсказки слов"), isOn: $preferences.completion)
                        Divider()
                        Toggle(HKText.t("Правописание"), isOn: $preferences.spelling)
                        Divider()
                        Toggle(HKText.t("Автокоррекция"), isOn: $preferences.autocorrection)
                        Divider()
                        Toggle(HKText.t("Звук клавиш"), isOn: $preferences.sound)
                        Divider()
                        Toggle(HKText.t("Предпросмотр буфера"), isOn: $preferences.clipboard)
                        Divider()
                        Toggle(HKText.t("Обучение словам"), isOn: Binding(get: { preferences.learning ?? true }, set: { preferences.learning = $0 }))
                        Text(HKText.t("После 10 использований слово получает повышенный приоритет в подходящем контексте. Уже введённые слова не навязываются повторно. Статистика остаётся на устройстве."))
                            .font(.footnote).foregroundColor(.secondary)
                        Divider()
                        Text(HKText.t("Размер букв")).font(.subheadline.weight(.medium))
                        Picker(HKText.t("Размер букв"), selection: $preferences.size) {
                            ForEach(LetterSize.allCases, id: \.rawValue) { size in
                                Text(size.shortTitle).tag(size.rawValue)
                            }
                        }.pickerStyle(.segmented)
                        if KeyboardPreferences.sharedDefaults != nil {
                            Label(HKText.t("Настройки синхронизируются автоматически"), systemImage: "checkmark.circle")
                                .font(.footnote).foregroundColor(.secondary)
                        } else {
                            Text(HKText.t("Настройки передаются через отдельный буфер HayKeys и не заменяют скопированный текст. Включите полный доступ, передайте настройки и нажмите ⚙ → Импорт настроек. Если импорт недоступен, измените параметры прямо на клавиатуре."))
                                .font(.footnote).foregroundColor(.secondary)
                            Button {
                                guard let data = preferences.transferData(),
                                      let board = UIPasteboard(name: UIPasteboard.Name(rawValue: KeyboardPreferences.transferBoardName), create: true) else {
                                    transferReady = false
                                    transferFailed = true
                                    return
                                }
                                board.setItems([[KeyboardPreferences.transferType: data]], options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(600)])
                                transferReady = true
                                transferFailed = false
                                practicing = true
                            } label: {
                                Label(HKText.t("Передать настройки"), systemImage: "arrow.down.to.line")
                                    .frame(maxWidth: .infinity)
                            }.buttonStyle(.borderedProminent)
                            if transferFailed {
                                Text(HKText.t("Передача недоступна. Измените настройки на клавиатуре."))
                                    .font(.footnote).foregroundColor(.secondary)
                            }
                            if transferReady {
                                Text(HKText.t("Пакет подготовлен. Выберите HayKeys, нажмите ⚙ и «Импорт настроек»."))
                                    .font(.footnote).foregroundColor(.secondary)
                            }
                        }
                        Button { practicing = true } label: {
                            Label(HKText.t("Открыть клавиатуру"), systemImage: "keyboard").frame(maxWidth: .infinity)
                        }.buttonStyle(.bordered)
                    }
                    .padding(18).background(Color(.secondarySystemGroupedBackground)).cornerRadius(18)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Попробуйте написать").font(.headline)
                        Text("Например: Բարև, շնորհակալություն։")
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
                            .accessibilityLabel("Поле для проверки армянской клавиатуры")
                        HStack {
                            Button("Очистить") { practice = "" }
                            Spacer()
                            Button("Скрыть клавиатуру") { practicing = false }
                        }
                        .font(.subheadline)
                        Button("Копировать и сохранить весь текст") {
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
                        Label("История буфера · до 100 текстов", systemImage: "doc.on.clipboard")
                            .font(.headline)
                    }
                    .padding(18).background(Color(.secondarySystemGroupedBackground)).cornerRadius(18)

                    VStack(alignment: .leading, spacing: 16) {
                        Text("Подключить клавиатуру").font(.headline)
                        step(1, "Откройте настройки iPhone", "Основные → Клавиатура → Клавиатуры → Новые клавиатуры.")
                        step(2, "Добавьте HayKeys", "В разделе сторонних клавиатур выберите HayKeys Armenian. Для подсказки буфера включите «Полный доступ»; обычный ввод работает без него.")
                        step(3, "Выберите её при вводе", "Нажмите поле ниже. Удерживайте 🌐 и выберите HayKeys Armenian.")
                        Button("Открыть настройки приложения") {
                            practicing = false
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                        .buttonStyle(.bordered)
                        Text("Кнопка открывает настройки приложения. Если пункта «Клавиатуры» там нет, пройдите по пути из шага 1.")
                            .font(.footnote).foregroundColor(.secondary)
                    }
                    .padding(18).background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(18)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Управление").font(.headline)
                        Text("⇧ — одна заглавная буква; два быстрых нажатия — Caps Lock. Удерживайте ⌫ для удаления. Удерживайте пробел и двигайте палец, чтобы перемещать курсор.")
                        Text("«և» находится в верхнем ряду на месте дефиса. Кнопка 123 открывает цифры в три ряда; #+= — символы (удерживайте отдельные символы для дополнительных вариантов); ԱԲԳ возвращает буквы. При вводе армянского слова сверху появляются подсказки. Нажмите ⚙, чтобы отдельно отключить подсказки, правописание или автокоррекцию. Автокоррекция исправляет однозначные опечатки при пробеле или вводе новой строки.")
                        Text("Удержание «ե» вводит «և», а удержание «ւ» вводит «ու». Дефис доступен на странице цифр.")
                        Text("Чтобы скрыть клавиатуру, удерживайте клавишу ввода. Надпись «Հայերեն» перенесена на пробел, дополнительной нижней полосы нет.")
                        Text("В полях паролей и некоторых приложениях iOS показывает системную клавиатуру. Для диктовки переключитесь на системную клавиатуру через 🌐.")
                    }
                    .font(.subheadline)

                    Text("Быстрый ввод: каждое завершённое армянское слово или выбор подсказки увеличивает его счётчик. После 10 использований слово получает повышенный приоритет среди вариантов. Учитываются последовательности из двух, трёх и четырёх слов: контекст важнее общей популярности. Персональное обучение хранит только локальные счётчики слов и коротких сочетаний, а не полные сообщения. Обучение можно отключить и очистить в меню ⚙ на клавиатуре. В приложении сохраняются только тексты, которые вы сами вставили в историю буфера. Нет отправки в сеть и аналитики. Для подсказки буфера включите «Полный доступ»; обычный ввод работает без него.")
                        .font(.footnote).foregroundColor(.secondary)
                    Text("Версия \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—")")
                        .font(.footnote).foregroundColor(.secondary)
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("HayKeys")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
        }
        .alert("Текст скопирован и сохранён в историю", isPresented: $savedCopy) {
            Button("ОК", role: .cancel) {}
        }
        .onChange(of: preferences) { value in
            value.save()
            transferReady = false
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active, KeyboardPreferences.sharedDefaults != nil { preferences = KeyboardPreferences.load() }
        }
        .navigationViewStyle(.stack)
        .tint(Color(red: 0.35, green: 0.29, blue: 0.78))
    }

    private func step(_ number: Int, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.subheadline.weight(.semibold))
                .frame(width: 26, height: 26)
                .background(Color.accentColor.opacity(0.12)).clipShape(Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.subheadline).foregroundColor(.secondary)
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
            self.error = "Не удалось открыть историю. Существующий файл не перезаписан: \(error.localizedDescription)"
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
            error = "Можно закрепить не больше \(ClipboardHistory.pinnedLimit) записей. Сначала открепите одну из них."
            return
        }
        save(updated)
    }

    func clear() {
        save(ClipboardHistory(), replacingUnreadable: true)
    }

    private func save(_ updated: ClipboardHistory, replacingUnreadable: Bool = false) {
        guard readable || replacingUnreadable else {
            error = "История недоступна. Чтобы начать заново, используйте «Удалить всю историю»."
            return
        }
        guard let fileURL else {
            error = "Папка истории недоступна. Попробуйте перезапустить HayKeys."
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
            self.error = "Не удалось сохранить историю: \(error.localizedDescription)"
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
                Text("Вставить в историю: скопируйте текст в любом приложении, откройте этот экран и нажмите кнопку выше. Хранятся последние 100 разных текстов; повтор перемещается в начало.")
                    .font(.footnote).foregroundColor(.secondary)
                Text("Закрепите до 10 важных записей кнопкой с булавкой. Они останутся в истории, даже когда добавятся новые тексты.")
                    .font(.footnote).foregroundColor(.secondary)
                Text("Автоматического перехвата копирования в других приложениях нет. Здесь сохраняются только тексты, которые вы сами добавили. Изображения и файлы не сохраняются.")
                    .font(.footnote).foregroundColor(.secondary)
                Text(searchTerm.isEmpty
                     ? "\(store.history.entries.count) / 100 · закреплено \(store.history.pinnedCount) / 10"
                     : "Найдено: \(visibleEntries.count) из \(store.history.entries.count)")
                    .font(.caption).foregroundColor(.secondary)
            }
            if let error = store.error {
                Section { Text(error).foregroundColor(.red) }
            }
            if store.history.entries.isEmpty {
                Section { Text("История пуста").foregroundColor(.secondary) }
            } else if visibleEntries.isEmpty {
                Section {
                    Text("Ничего не найдено").foregroundColor(.secondary)
                    Button("Сбросить поиск") { searchQuery = "" }
                }
            }
            ForEach(visibleEntries) { entry in
                Section {
                    if entry.isPinned {
                        Label("Закреплено", systemImage: "pin.fill")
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
                        .accessibilityLabel(entry.isPinned ? "Открепить запись" : "Закрепить запись")
                        .accessibilityHint("Закреплённые записи не удаляются автоматически при добавлении новых")
                        Button {
                            UIPasteboard.general.string = entry.text
                            copied = true
                        } label: { Label("Копировать", systemImage: "doc.on.doc") }
                        .buttonStyle(.borderless)
                        Button(role: .destructive) { store.remove(entry.id) } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Удалить запись")
                    }
                }
            }
            Section {
                Button("Удалить всю историю", role: .destructive) { confirmClear = true }
                    .disabled(store.history.entries.isEmpty && store.error == nil)
                Text("Записи хранятся в приложении на этом iPhone и не отправляются в сеть. История не включается в резервную копию; удаление приложения удалит её.")
                    .font(.footnote).foregroundColor(.secondary)
            }
        }
        .navigationTitle("История буфера")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $searchQuery,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Найти сохранённый текст"
        )
        .alert("Скопировано", isPresented: $copied) { Button("ОК", role: .cancel) {} }
        .confirmationDialog("Удалить всю историю, включая закреплённые записи?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Удалить", role: .destructive) { store.clear() }
        }
    }
}

