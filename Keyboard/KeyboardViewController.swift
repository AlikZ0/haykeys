import UIKit

final class SoundInputView: UIInputView, UIInputViewAudioFeedback {
    var clicksEnabled = true
    var enableInputClicksWhenVisible: Bool { clicksEnabled }
}

final class KeyboardViewController: UIInputViewController {
    private var state = KeyboardState()
    private var letterSize = LetterSize.resolve(UserDefaults.standard.string(forKey: LetterSize.storageKey))
    private var renderCache = KeyboardRenderCache()
    private var lastReturnType: UIReturnKeyType?
    private var contextRefreshPending = false
    private var contextRefreshWork: DispatchWorkItem?
    private var fieldRequestsDark = false
    private var lastKeyEditAt: TimeInterval = 0
    private var settingsBar: UIStackView?
    private weak var settingsSoundButton: UIButton?
    private var appliedTheme: KeyboardTheme?
    private var geometry = KeyboardGeometry(width: 402, landscape: false)
    private let root = UIStackView()
    private var clipboardButton: UIView?
    private var automaticClipboardPreview = (UserDefaults.standard.object(forKey: "haykeys.clipboard.preview.v2") as? Bool) ?? true
    private weak var settingsClipboardButton: UIButton?
    private var clipboardValue: String?
    private var cachedClipboardPreview: String?
    private var clipboardSeenChange: Int?
    private var clipboardAttemptedChange: Int?
    private var clipboardHideWork: DispatchWorkItem?
    private var clipboardVisibleSession = false
    private var clipboardRefreshWork: DispatchWorkItem?
    private var clipboardSessionStartedAt: TimeInterval = 0
    private var clipboardExtraHeight: CGFloat { clipboardButton == nil ? 0 : 34 }
    private var keyRows: [UIStackView] = []
    private var keyButtons: [KeyButton] = []
    private var shiftButton: KeyButton?
    private var returnButton: KeyButton?
    private var globeButton: KeyButton?
    private var spaceLanguageLabel: UILabel?
    private var bottomRow: UIStackView?
    private var bottomInsetConstraint: NSLayoutConstraint?
    private var topInsetConstraint: NSLayoutConstraint?
    private var showsGlobe = false
    private var heightConstraint: NSLayoutConstraint?
    private var deleteTimer: Timer?
    private var deleteRepeat = BackspaceRepeatState()
    private var doubleSpaceState = ArmenianDoubleSpaceState()
    private var deleteDocumentIdentifier: UUID?
    private var previousKeyboardType: UIKeyboardType?
    private var cursorX: CGFloat = 0

    override func loadView() {
        let keyboardView = SoundInputView(frame: .zero, inputViewStyle: .keyboard)
        keyboardView.allowsSelfSizing = true
        keyboardView.backgroundColor = .clear
        inputView = keyboardView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        primaryLanguage = "hy"
        pasteConfiguration = UIPasteConfiguration(acceptableTypeIdentifiers: ["public.text", "public.url"])
        NotificationCenter.default.addObserver(
            self, selector: #selector(extensionHostWillResignActive(_:)),
            name: .NSExtensionHostWillResignActive, object: nil
        )
        NotificationCenter.default.addObserver(self, selector: #selector(clipboardChanged), name: UIPasteboard.changedNotification, object: nil)
        applyInputTraits()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        (inputView as? SoundInputView)?.clicksEnabled = KeyboardSettings.soundEnabled(
            stored: UserDefaults.standard.object(forKey: KeyboardSettings.soundKey) as? Bool
        )
        clipboardVisibleSession = true
        clipboardSeenChange = nil
        clipboardAttemptedChange = nil
        cachedClipboardPreview = nil
        clipboardSessionStartedAt = ProcessInfo.processInfo.systemUptime
        applyInputTraits()
        refreshFieldAppearance()
        refresh()
        scheduleClipboardRefresh()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        clipboardVisibleSession = true
        scheduleClipboardRefresh()
        scheduleContextRefresh()
    }

    override func viewWillDisappear(_ animated: Bool) {
        clipboardVisibleSession = false
        clipboardRefreshWork?.cancel()
        clipboardRefreshWork = nil
        hideClipboard()
        cachedClipboardPreview = nil
        clipboardAttemptedChange = nil
        clipboardSeenChange = nil
        contextRefreshWork?.cancel()
        contextRefreshWork = nil
        contextRefreshPending = false
        closeSettings()
        stopDeleting()
        doubleSpaceState.reset()
        super.viewWillDisappear(animated)
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        stopDeleting()
        super.viewWillTransition(to: size, with: coordinator)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard view.bounds.width > 0 else { return }
        if showsGlobe != needsInputModeSwitchKey {
            buildKeyboard()
            return
        }
        // Face ID iPhones provide the globe/dictation area outside this extension.
        let compact = traitCollection.verticalSizeClass == .compact || view.bounds.width > 560
        // The landscape host reserves horizontal space for the system controls.
        // Use the same safe horizontal bounds for key placement and width calculations.
        let availableWidth = max(0, view.bounds.width - view.safeAreaInsets.left - view.safeAreaInsets.right)
        guard availableWidth > 0 else { return }
        let next = KeyboardGeometry(width: Double(availableWidth), landscape: compact)
        if geometry.width != next.width || geometry.landscape != next.landscape {
            geometry = next
            updateGeometry()
        }
        // The system already owns the globe/microphone area beneath this view.
        // Adding its bottom inset here creates an extra empty strip.
        let height = CGFloat(geometry.preferredHeight) + clipboardExtraHeight
        if let heightConstraint, abs(heightConstraint.constant - height) > 0.5 {
            heightConstraint.constant = height
        }
    }

    override func textWillChange(_ textInput: UITextInput?) {
        super.textWillChange(textInput)
        scheduleContextRefresh()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        scheduleContextRefresh()
    }

    override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        scheduleContextRefresh()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        refresh()
    }

    private func applyInputTraits() {
        let type = textDocumentProxy.keyboardType ?? .default
        guard previousKeyboardType != type else { return }
        previousKeyboardType = type
        switch type {
        case .numberPad, .decimalPad, .numbersAndPunctuation, .asciiCapableNumberPad:
            state.selectPage(.numbers)
        default:
            state.selectPage(.letters)
        }
        buildKeyboard()
    }

    private func buildKeyboard() {
        // The clipboard panel is independent of the key rows.
        closeSettings()
        stopDeleting()
        renderCache.reset()
        lastReturnType = nil
        root.removeFromSuperview()
        root.arrangedSubviews.forEach { $0.removeFromSuperview() }
        keyRows.removeAll()
        keyButtons.removeAll()
        shiftButton = nil
        returnButton = nil
        globeButton = nil
        spaceLanguageLabel = nil
        showsGlobe = needsInputModeSwitchKey

        root.axis = .vertical
        root.spacing = CGFloat(geometry.rowGap)
        root.translatesAutoresizingMaskIntoConstraints = false
        root.semanticContentAttribute = .forceLeftToRight
        root.insetsLayoutMarginsFromSafeArea = false
        view.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 6),
            root.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -6)
        ])
        let topInset = root.topAnchor.constraint(equalTo: view.topAnchor, constant: CGFloat(geometry.topInset))
        topInset.isActive = true
        topInsetConstraint = topInset
        let bottomInset = root.bottomAnchor.constraint(
            equalTo: view.bottomAnchor, constant: -CGFloat(geometry.bottomInset)
        )
        bottomInset.isActive = true
        bottomInsetConstraint = bottomInset
        if heightConstraint == nil {
            let constraint = view.heightAnchor.constraint(equalToConstant: CGFloat(geometry.preferredHeight))
            constraint.priority = UILayoutPriority(999)
            constraint.isActive = true
            heightConstraint = constraint
        }

        for (index, values) in KeyboardLayout.rows(for: state.page).enumerated() {
            let row = makeRow()
            if index == 3 {
                if state.page == .letters {
                    let key = makeKey(action: .shift, special: true)
                    key.accessibilityLabel = "Заглавные буквы"
                    key.accessibilityHint = "Двойное нажатие включает Caps Lock"
                    shiftButton = key
                    row.addArrangedSubview(key)
                } else {
                    let next: KeyboardPage = state.page == .numbers ? .symbols : .numbers
                    let key = makeKey(action: .page(next), special: true)
                    key.setTitle(next == .symbols ? "#+=" : "123", for: .normal)
                    key.accessibilityLabel = next == .symbols ? "Символы" : "Цифры"
                    key.titleLabel?.font = .systemFont(ofSize: 17, weight: .medium)
                    row.addArrangedSubview(key)
                }
            }
            for value in values {
                row.addArrangedSubview(makeKey(action: .insert(value)))
            }
            if index == 3 {
                let key = makeKey(action: .backspace, special: true)
                key.setImage(UIImage(systemName: "delete.left"), for: .normal)
                key.accessibilityLabel = "Удалить"
                key.accessibilityHint = "Удерживайте для удаления с постепенным ускорением"
                row.addArrangedSubview(key)
            }
            root.addArrangedSubview(row)
            if let first = keyRows.first {
                row.heightAnchor.constraint(equalTo: first.heightAnchor).isActive = true
            }
            keyRows.append(row)
        }

        let bottom = makeRow()
        bottom.distribution = .fill
        bottomRow = bottom
        let mode = makeKey(action: .page(state.page == .letters ? .numbers : .letters), special: true)
        mode.setTitle(state.page == .letters ? "123" : "ԱԲԳ", for: .normal)
        mode.titleLabel?.font = .systemFont(ofSize: 21, weight: .medium)
        mode.accessibilityLabel = state.page == .letters ? "Цифры и символы" : "Армянские буквы"
        mode.accessibilityHint = "Удерживайте для настройки размера букв и звука"
        mode.accessibilityCustomActions = [UIAccessibilityCustomAction(name: "Настройки клавиатуры", target: self, selector: #selector(openAccessibleSettings))]
        let settingsGesture = UILongPressGestureRecognizer(target: self, action: #selector(openSettingsGesture(_:)))
        settingsGesture.minimumPressDuration = 0.35
        settingsGesture.cancelsTouchesInView = true
        mode.addGestureRecognizer(settingsGesture)
        let settingsMark = UILabel()
        settingsMark.text = "Aa"
        settingsMark.font = .systemFont(ofSize: 8, weight: .medium)
        settingsMark.textColor = .secondaryLabel
        settingsMark.isUserInteractionEnabled = false
        settingsMark.isAccessibilityElement = false
        settingsMark.translatesAutoresizingMaskIntoConstraints = false
        mode.addSubview(settingsMark)
        NSLayoutConstraint.activate([
            settingsMark.trailingAnchor.constraint(equalTo: mode.trailingAnchor, constant: -4),
            settingsMark.topAnchor.constraint(equalTo: mode.topAnchor, constant: 2)
        ])
        let space = makeKey(action: .space)
        space.accessibilityLabel = "Пробел"
        space.accessibilityHint = "Двойное нажатие после армянского слова вводит վերջակետ։; удерживайте и двигайте палец для перемещения курсора"
        let cursorGesture = UILongPressGestureRecognizer(target: self, action: #selector(moveCursor(_:)))
        cursorGesture.minimumPressDuration = 0.35
        cursorGesture.delaysTouchesBegan = false
        cursorGesture.delaysTouchesEnded = false
        space.addGestureRecognizer(cursorGesture)
        let language = UILabel()
        language.text = "Հայերեն"
        language.font = .systemFont(ofSize: 10, weight: .regular)
        language.isUserInteractionEnabled = false
        language.isAccessibilityElement = false
        language.translatesAutoresizingMaskIntoConstraints = false
        space.addSubview(language)
        NSLayoutConstraint.activate([
            language.trailingAnchor.constraint(equalTo: space.trailingAnchor, constant: -7),
            language.bottomAnchor.constraint(equalTo: space.bottomAnchor, constant: -4)
        ])
        spaceLanguageLabel = language
        let lineBreak = makeKey(action: .lineBreak, special: true)
        lineBreak.titleLabel?.font = .systemFont(ofSize: 17, weight: .medium)
        lineBreak.titleLabel?.minimumScaleFactor = 0.65
        lineBreak.accessibilityLabel = "Ввод"
        lineBreak.accessibilityHint = "Удерживайте, чтобы скрыть клавиатуру"
        lineBreak.addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(hideKeyboard(_:))))
        returnButton = lineBreak
        bottom.addArrangedSubview(mode)
        if showsGlobe {
            let globe = KeyButton(special: true)
            globe.setImage(UIImage(systemName: "globe"), for: .normal)
            globe.accessibilityLabel = "Сменить клавиатуру"
            globe.accessibilityHint = "Удерживайте, чтобы открыть список клавиатур"
            globe.addTarget(self, action: #selector(playKeyClick), for: .touchDown)
            globe.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
            bottom.addArrangedSubview(globe)
            globe.widthAnchor.constraint(equalTo: mode.widthAnchor, multiplier: 0.5).isActive = true
            globeButton = globe
            keyButtons.append(globe)
        }
        [space, lineBreak].forEach { bottom.addArrangedSubview($0) }
        NSLayoutConstraint.activate([
            space.widthAnchor.constraint(equalTo: mode.widthAnchor, multiplier: 2.25),
            lineBreak.widthAnchor.constraint(equalTo: mode.widthAnchor, multiplier: 1.1)
        ])
        root.addArrangedSubview(bottom)
        if let first = keyRows.first {
            bottom.heightAnchor.constraint(equalTo: first.heightAnchor).isActive = true
        }

        updateGeometry()
        refreshFieldAppearance()
        refresh()
    }

    private func updateGeometry() {
        root.spacing = CGFloat(geometry.rowGap)
        bottomInsetConstraint?.constant = -CGFloat(geometry.bottomInset)
        topInsetConstraint?.constant = CGFloat(geometry.topInset) + clipboardExtraHeight
        let rows = KeyboardLayout.rows(for: state.page)
        for (index, row) in keyRows.enumerated() {
            let count = rows[index].count + (index == 3 ? 2 : 0)
            let inset = CGFloat(geometry.inset(for: count))
            row.spacing = CGFloat(geometry.keyGap)
            row.isLayoutMarginsRelativeArrangement = true
            row.insetsLayoutMarginsFromSafeArea = false
            row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: inset, bottom: 0, trailing: inset)
        }
        bottomRow?.spacing = CGFloat(geometry.keyGap)
        for key in keyButtons {
            if case .insert? = key.keyAction {
                key.titleLabel?.font = .systemFont(ofSize: CGFloat(letterSize.points(narrow: geometry.narrow, landscape: geometry.landscape)), weight: .regular)
            }
        }
    }

    private func makeRow() -> UIStackView {
        let row = KeyRow()
        row.axis = .horizontal
        row.spacing = CGFloat(geometry.keyGap)
        row.distribution = .fillEqually
        row.semanticContentAttribute = .forceLeftToRight
        return row
    }

    private func makeKey(action: KeyAction, special: Bool = false) -> KeyButton {
        let key = KeyButton(action: action, special: special)
        if case .backspace = action {
            key.addTarget(self, action: #selector(startDeleting), for: .touchDown)
            key.addTarget(self, action: #selector(stopDeleting),
                          for: [.touchUpInside, .touchUpOutside, .touchCancel, .touchDragExit])
        } else if case .insert(let value) = action, value != "ե" && value != "ւ" {
            // Plain character keys should feel instant, like the system keyboard.
            key.addTarget(self, action: #selector(keyTapped(_:)), for: .touchDown)
        } else {
            key.addTarget(self, action: #selector(keyTapped(_:)), for: .touchUpInside)
        }
        if case .insert(let value) = action, value == "ե" || value == "ւ" {
            key.alternateText = value == "ե" ? "և" : "ու"
            key.accessibilityHint = "Удерживайте для \(key.alternateText ?? "")"
            let alternateGesture = UILongPressGestureRecognizer(
                target: self, action: #selector(insertAlternate(_:))
            )
            alternateGesture.minimumPressDuration = 0.4
            alternateGesture.delaysTouchesBegan = false
            alternateGesture.delaysTouchesEnded = false
            key.addGestureRecognizer(alternateGesture)
        }
        keyButtons.append(key)
        return key
    }

    @objc private func insertAlternate(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began,
              let key = gesture.view as? KeyButton,
              let text = key.alternateText else { return }
        doubleSpaceState.reset()
        insert(state.output(for: text))
        playKeyClick()
    }

    @objc private func keyTapped(_ sender: KeyButton) {
        guard let action = sender.keyAction else { return }
        switch action {
        case .insert(let text):
            doubleSpaceState.reset()
            insert(state.output(for: text))
            playKeyClick()
        case .space:
            insertSpace()
            playKeyClick()
        case .lineBreak:
            doubleSpaceState.reset()
            insert("\n")
            playKeyClick()
        case .shift:
            doubleSpaceState.reset()
            state.tapShift(at: Date.timeIntervalSinceReferenceDate)
            refresh()
            playKeyClick()
        case .page(let page):
            doubleSpaceState.reset()
            state.selectPage(page)
            buildKeyboard()
            playKeyClick()
        case .dismiss:
            doubleSpaceState.reset()
            dismissKeyboard()
            playKeyClick()
        case .backspace:
            doubleSpaceState.reset()
            break // Handled on touchDown, including press-and-hold.
        }
    }

    private func insertSpace() {
        // Avoid punctuation substitution in URL, email, numeric and other special fields.
        guard (textDocumentProxy.keyboardType ?? .default) == .default else {
            doubleSpaceState.reset()
            insert(" ")
            return
        }
        let shouldInsertFullStop = doubleSpaceState.shouldReplaceSecondSpace(
            at: Date.timeIntervalSinceReferenceDate,
            documentIdentifier: textDocumentProxy.documentIdentifier,
            contextBeforeInput: textDocumentProxy.documentContextBeforeInput
        )
        if shouldInsertFullStop {
            textDocumentProxy.deleteBackward() // Replace only the preceding space.
            insert("։ ")
        } else {
            insert(" ")
        }
    }

    private func insert(_ text: String) {
        deferClipboardHide()
        let previousShift = state.shift
        lastKeyEditAt = ProcessInfo.processInfo.systemUptime
        state.didInsert(text)
        textDocumentProxy.insertText(text)
        if previousShift != state.shift { refresh() }
    }

    @objc private func clipboardChanged() {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.clipboardVisibleSession else { return }
            self.clipboardSessionStartedAt = ProcessInfo.processInfo.systemUptime
            self.scheduleClipboardRefresh()
        }
    }

    private func scheduleClipboardRefresh(attempt: Int = 0) {
        clipboardRefreshWork?.cancel()
        guard clipboardVisibleSession else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.clipboardRefreshWork = nil
            guard self.clipboardVisibleSession,
                  self.lastKeyEditAt < self.clipboardSessionStartedAt else { return }
            self.refreshClipboard(attempt: attempt)
        }
        clipboardRefreshWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + (attempt == 0 ? 0.1 : 0.35), execute: work)
    }

    private func refreshClipboard(attempt: Int) {
        guard clipboardVisibleSession, settingsBar == nil else { return }
        guard hasFullAccess, view.window != nil else {
            if attempt < 3 { scheduleClipboardRefresh(attempt: attempt + 1) }
            return
        }
        let board = UIPasteboard.general
        let change = board.changeCount
        if clipboardButton != nil, clipboardSeenChange == change { return }
        hideClipboard()
        guard board.hasStrings || board.hasURLs else {
            if attempt < 3 { scheduleClipboardRefresh(attempt: attempt + 1) }
            return
        }
        let previouslyAttempted = clipboardAttemptedChange == change
        clipboardSeenChange = change
        // Reading actual contents requires system permission. Never retry automatically.
        if !previouslyAttempted { cachedClipboardPreview = nil }
        if automaticClipboardPreview {
            if !previouslyAttempted {
                clipboardAttemptedChange = change
                cachedClipboardPreview = readClipboard(board)
            }
            clipboardValue = cachedClipboardPreview
        }
        if let value = clipboardValue, let preview = ClipboardPreview.title(for: value) {
            let button = UIButton(type: .system)
            let title = UILabel()
            title.text = preview
            title.font = .systemFont(ofSize: 16)
            title.textAlignment = .center
            title.lineBreakMode = .byTruncatingTail
            title.textColor = resolvedTheme == .dark ? .white : .black
            let subtitle = UILabel()
            subtitle.text = "Вставить из буфера"
            subtitle.font = .systemFont(ofSize: 12)
            subtitle.textAlignment = .center
            subtitle.textColor = resolvedTheme == .dark ? UIColor(white: 0.62, alpha: 1) : .gray
            let labels = UIStackView(arrangedSubviews: [title, subtitle])
            labels.axis = .vertical
            labels.spacing = 0
            labels.isUserInteractionEnabled = false
            labels.translatesAutoresizingMaskIntoConstraints = false
            button.addSubview(labels)
            NSLayoutConstraint.activate([
                labels.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 12),
                labels.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -12),
                labels.centerYAnchor.constraint(equalTo: button.centerYAnchor)
            ])
            button.accessibilityLabel = "Вставить из буфера: " + preview
            button.addTarget(self, action: #selector(pasteClipboard), for: .touchUpInside)
            installClipboardPanel(button)
        } else {
            let config = UIPasteControl.Configuration()
            config.displayMode = .iconAndLabel
            config.cornerStyle = .capsule
            config.baseBackgroundColor = resolvedTheme == .dark ? UIColor(white: 0.28, alpha: 1) : .white
            config.baseForegroundColor = resolvedTheme == .dark ? .white : .black
            let control = UIPasteControl(configuration: config)
            control.target = self
            control.overrideUserInterfaceStyle = resolvedTheme == .dark ? .dark : .light
            let container = UIView()
            control.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(control)
            NSLayoutConstraint.activate([
                control.centerXAnchor.constraint(equalTo: container.centerXAnchor),
                control.centerYAnchor.constraint(equalTo: container.centerYAnchor),
                control.widthAnchor.constraint(equalToConstant: 160),
                control.heightAnchor.constraint(equalToConstant: 32)
            ])
            installClipboardPanel(container)
        }
    }

    private func installClipboardPanel(_ panel: UIView) {
        panel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(panel)
        clipboardButton = panel
        NSLayoutConstraint.activate([
            panel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            panel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            panel.topAnchor.constraint(equalTo: view.topAnchor, constant: 2),
            panel.heightAnchor.constraint(equalToConstant: 32)
        ])
        updateClipboardGeometry()
    }

    // Read only one representation per attempt to avoid duplicate permission requests.
    private func readClipboard(_ board: UIPasteboard) -> String? {
        if board.hasStrings, let text = board.string, !text.isEmpty { return text }
        if board.hasURLs { return board.url?.absoluteString }
        if board.hasStrings { return nil }
        return board.string
    }

    override func paste(itemProviders: [NSItemProvider]) {
        guard clipboardVisibleSession else { return }
        let document = textDocumentProxy.documentIdentifier
        let finish: (String?) -> Void = { [weak self] value in
            guard let value, !value.isEmpty else { return }
            DispatchQueue.main.async {
                guard let self, self.clipboardVisibleSession,
                      self.textDocumentProxy.documentIdentifier == document else { return }
                self.doubleSpaceState.reset()
                self.insert(value)
                self.hideClipboard()
            }
        }
        let url = itemProviders.first { $0.canLoadObject(ofClass: NSURL.self) }
        if let provider = itemProviders.first(where: { $0.canLoadObject(ofClass: NSString.self) }) {
            provider.loadObject(ofClass: NSString.self) { object, _ in
                if let text = object as? String, !text.isEmpty { finish(text) }
                else if let url { url.loadObject(ofClass: NSURL.self) { object, _ in finish((object as? NSURL)?.absoluteString) } }
            }
        } else if let url {
            url.loadObject(ofClass: NSURL.self) { object, _ in finish((object as? NSURL)?.absoluteString) }
        }
    }

    private func updateClipboardGeometry() {
        topInsetConstraint?.constant = CGFloat(geometry.topInset) + clipboardExtraHeight
        heightConstraint?.constant = CGFloat(geometry.preferredHeight) + clipboardExtraHeight
    }

    private func hideClipboard() {
        clipboardHideWork?.cancel()
        clipboardHideWork = nil
        clipboardValue = nil
        guard let button = clipboardButton else { return }
        button.removeFromSuperview()
        clipboardButton = nil
        updateClipboardGeometry()
    }

    private func deferClipboardHide() {
        guard clipboardButton != nil else { return }
        clipboardHideWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.hideClipboard() }
        clipboardHideWork = work
        // Keep key positions stable during a burst of typing.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7, execute: work)
    }

    @objc private func pasteClipboard() {
        guard hasFullAccess else { hideClipboard(); return }
        guard let value = clipboardValue, !value.isEmpty else {
            hideClipboard()
            clipboardSessionStartedAt = ProcessInfo.processInfo.systemUptime
            scheduleClipboardRefresh()
            return
        }
        doubleSpaceState.reset()
        insert(value)
        hideClipboard()
    }

    @objc private func playKeyClick() {
        guard (inputView as? SoundInputView)?.clicksEnabled == true else { return }
        UIDevice.current.playInputClick()
    }

    @objc private func openAccessibleSettings() -> Bool {
        openSettings()
        return true
    }

    @objc private func openSettingsGesture(_ gesture: UILongPressGestureRecognizer) {
        if gesture.state == .began { openSettings() }
    }

    private func openSettings() {
        hideClipboard()
        guard settingsBar == nil else { return }
        stopDeleting()
        doubleSpaceState.reset()
        if state.page != .letters {
            state.selectPage(.letters)
            buildKeyboard()
        }
        guard let bottom = bottomRow else { return }
        let sizes = LetterSize.allCases
        let control = UISegmentedControl(items: sizes.map(\.shortTitle))
        control.setTitleTextAttributes([.font: UIFont.systemFont(ofSize: 13, weight: .medium)], for: .normal)
        control.selectedSegmentIndex = sizes.firstIndex(of: letterSize) ?? 1
        control.accessibilityLabel = "Размер букв"
        control.addTarget(self, action: #selector(changeLetterSize(_:)), for: .valueChanged)
        let sound = UIButton(type: .system)
        sound.addTarget(self, action: #selector(toggleSettingsSound), for: .touchUpInside)
        sound.widthAnchor.constraint(equalToConstant: 44).isActive = true
        settingsSoundButton = sound
        updateSettingsSoundIcon()
        let done = UIButton(type: .system)
        done.setImage(UIImage(systemName: "checkmark"), for: .normal)
        done.accessibilityLabel = "Готово"
        done.widthAnchor.constraint(equalToConstant: 44).isActive = true
        done.addTarget(self, action: #selector(closeSettings), for: .touchUpInside)
        let clipboard = UIButton(type: .system)
        clipboard.widthAnchor.constraint(equalToConstant: 36).isActive = true
        clipboard.addTarget(self, action: #selector(toggleClipboardPreview), for: .touchUpInside)
        settingsClipboardButton = clipboard
        updateClipboardSettingsIcon()
        let bar = UIStackView(arrangedSubviews: [control, sound, clipboard, done])
        bar.axis = .horizontal
        bar.spacing = 4
        bar.alignment = .fill
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.backgroundColor = .secondarySystemBackground
        bar.layer.cornerRadius = 8
        view.addSubview(bar)
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: bottom.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: bottom.trailingAnchor),
            bar.topAnchor.constraint(equalTo: bottom.topAnchor),
            bar.bottomAnchor.constraint(equalTo: bottom.bottomAnchor)
        ])
        settingsBar = bar
        bottom.alpha = 0
        bottom.isUserInteractionEnabled = false
        bottom.accessibilityElementsHidden = true
        for row in keyRows { row.isUserInteractionEnabled = false; row.accessibilityElementsHidden = true }
        UIAccessibility.post(notification: .layoutChanged, argument: control)
    }

    @objc private func changeLetterSize(_ control: UISegmentedControl) {
        guard LetterSize.allCases.indices.contains(control.selectedSegmentIndex) else { return }
        letterSize = LetterSize.allCases[control.selectedSegmentIndex]
        UserDefaults.standard.set(letterSize.rawValue, forKey: LetterSize.storageKey)
        updateGeometry()
    }

    @objc private func toggleSettingsSound() {
        guard let input = inputView as? SoundInputView else { return }
        input.clicksEnabled.toggle()
        UserDefaults.standard.set(input.clicksEnabled, forKey: KeyboardSettings.soundKey)
        updateSettingsSoundIcon()
    }

    private func updateSettingsSoundIcon() {
        let enabled = (inputView as? SoundInputView)?.clicksEnabled ?? true
        settingsSoundButton?.setImage(UIImage(systemName: enabled ? "speaker.wave.2" : "speaker.slash"), for: .normal)
        settingsSoundButton?.accessibilityLabel = enabled ? "Выключить звук" : "Включить звук"
    }

    @objc private func toggleClipboardPreview() {
        automaticClipboardPreview.toggle()
        UserDefaults.standard.set(automaticClipboardPreview, forKey: "haykeys.clipboard.preview.v2")
        clipboardSeenChange = nil
        clipboardAttemptedChange = nil
        cachedClipboardPreview = nil
        updateClipboardSettingsIcon()
    }

    private func updateClipboardSettingsIcon() {
        settingsClipboardButton?.setImage(UIImage(systemName: automaticClipboardPreview ? "eye" : "eye.slash"), for: .normal)
        settingsClipboardButton?.accessibilityLabel = automaticClipboardPreview ? "Отключить предпросмотр буфера" : "Включить предпросмотр буфера (может запросить разрешение iOS)"
    }

    @objc private func closeSettings() {
        guard let bar = settingsBar else { return }
        bar.removeFromSuperview()
        settingsBar = nil
        settingsSoundButton = nil
        settingsClipboardButton = nil
        bottomRow?.alpha = 1
        bottomRow?.isUserInteractionEnabled = true
        bottomRow?.accessibilityElementsHidden = false
        for row in keyRows { row.isUserInteractionEnabled = true; row.accessibilityElementsHidden = false }
        if clipboardVisibleSession { scheduleClipboardRefresh() }
    }

    private var resolvedTheme: KeyboardTheme {
        let interfaceIsDark = traitCollection.userInterfaceStyle == .dark ||
            view.traitCollection.userInterfaceStyle == .dark ||
            view.window?.traitCollection.userInterfaceStyle == .dark
        return KeyboardTheme.resolve(
            interfaceIsDark: interfaceIsDark,
            fieldRequestsDark: fieldRequestsDark
        )
    }

    private func refreshFieldAppearance() {
        fieldRequestsDark = textDocumentProxy.keyboardAppearance == .dark
        let returnType = textDocumentProxy.returnKeyType ?? .default
        if lastReturnType != returnType {
            lastReturnType = returnType
            updateReturnLabel(returnType)
        }
    }

    private func refresh() {
        guard isViewLoaded else { return }
        let theme = resolvedTheme
        appliedTheme = theme
        let changes = renderCache.update(KeyboardRenderSnapshot(page: state.page, shift: state.shift, theme: theme))
        let dark = theme == .dark
        if changes.colors { view.backgroundColor = .clear }
        if changes.labels || changes.colors {
            for key in keyButtons {
                if changes.labels, case .insert(let value)? = key.keyAction {
                    let output = state.output(for: value)
                    key.setTitle(output, for: .normal)
                    key.accessibilityLabel = output
                }
                if changes.colors {
                    key.isDark = dark
                    key.updateColors()
                }
            }
        }
        if changes.shift {
            let shiftIcon = state.shift == .locked ? "capslock.fill" :
                (state.shift == .once ? "shift.fill" : "shift")
            shiftButton?.setImage(UIImage(systemName: shiftIcon), for: .normal)
            shiftButton?.isActive = state.shift != .off
            shiftButton?.accessibilityValue = state.shift == .locked ? "Caps Lock" :
                (state.shift == .once ? "Одна заглавная буква" : "Строчные буквы")
            shiftButton?.updateColors()
        }
        if changes.colors {
            spaceLanguageLabel?.textColor = (dark ? UIColor.white : UIColor.black).withAlphaComponent(0.28)
        }
    }

    private func updateReturnLabel(_ returnType: UIReturnKeyType) {
        let title: String?
        switch returnType {
        case .go: title = "Գնալ"
        case .search, .google, .yahoo: title = "Որոնել"
        case .send: title = "Ուղարկել"
        case .done: title = "Պատրաստ"
        case .next: title = "Հաջորդ"
        default: title = nil
        }
        returnButton?.setTitle(title, for: .normal)
        returnButton?.setImage(title == nil ? UIImage(systemName: "return") : nil, for: .normal)
    }

    private func scheduleContextRefresh() {
        // Coalesce host callbacks; never fetch field traits for every character.
        guard !contextRefreshPending else { return }
        contextRefreshPending = true
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.contextRefreshPending = false
            self.contextRefreshWork = nil
            guard self.isViewLoaded, self.view.window != nil else { return }
            if ProcessInfo.processInfo.systemUptime - self.lastKeyEditAt < 0.15 {
                self.scheduleContextRefresh()
                return
            }
            self.applyInputTraits()
            self.refreshFieldAppearance()
            self.refresh()
        }
        contextRefreshWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: work)
    }

    @objc private func startDeleting() {
        doubleSpaceState.reset()
        stopDeleting()
        let session = deleteRepeat.begin()
        deleteDocumentIdentifier = textDocumentProxy.documentIdentifier
        deleteOneCharacter()
        scheduleDeletion(after: BackspaceRepeatState.initialDelay, session: session)
    }

    private func scheduleDeletion(after delay: TimeInterval, session: UInt64) {
        guard deleteRepeat.isActive(session: session) else { return }
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            guard let self, self.deleteRepeat.isActive(session: session) else { return }
            guard self.isViewLoaded, self.view.window != nil,
                  self.textDocumentProxy.documentIdentifier == self.deleteDocumentIdentifier else {
                self.stopDeleting()
                return
            }
            self.deleteOneCharacter()
            if let nextDelay = self.deleteRepeat.delayAfterRepeat(session: session) {
                self.scheduleDeletion(after: nextDelay, session: session)
            }
        }
        deleteTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func deleteOneCharacter() {
        deferClipboardHide()
        lastKeyEditAt = ProcessInfo.processInfo.systemUptime
        textDocumentProxy.deleteBackward()
        playKeyClick()
    }

    @objc private func stopDeleting() {
        deleteRepeat.cancel()
        deleteTimer?.invalidate()
        deleteTimer = nil
        deleteDocumentIdentifier = nil
    }

    @objc private func extensionHostWillResignActive(_ notification: Notification) {
        clipboardVisibleSession = false
        clipboardRefreshWork?.cancel()
        clipboardRefreshWork = nil
        hideClipboard()
        stopDeleting()
    }

    @objc private func hideKeyboard(_ gesture: UILongPressGestureRecognizer) {
        if gesture.state == .began { dismissKeyboard() }
    }

    @objc private func moveCursor(_ gesture: UILongPressGestureRecognizer) {
        let x = gesture.location(in: view).x
        switch gesture.state {
        case .began:
            doubleSpaceState.reset()
            cursorX = x
            spaceLanguageLabel?.text = "↔"
        case .changed:
            let steps = Int((x - cursorX) / 10)
            if steps != 0 {
                textDocumentProxy.adjustTextPosition(byCharacterOffset: steps)
                cursorX += CGFloat(steps) * 10
            }
        case .ended, .cancelled, .failed:
            spaceLanguageLabel?.text = "Հայերեն"
        default: break
        }
    }
}
