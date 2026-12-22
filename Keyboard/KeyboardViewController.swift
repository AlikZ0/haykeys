import UIKit

final class SoundInputView: UIInputView, UIInputViewAudioFeedback {
    var clicksEnabled = true
    var enableInputClicksWhenVisible: Bool { clicksEnabled }
}

// Vertical dragging must work even when a gesture starts on a control.
private final class SettingsScrollView: UIScrollView {
    private weak var contentStack: UIStackView?
    private var measuredWidth: CGFloat = -1

    func installContent(_ stack: UIStackView) {
        contentStack = stack
        addSubview(stack)
        measuredWidth = -1
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let stack = contentStack, bounds.width > 0 else { return }
        let width = bounds.width
        // Measure only when width changes, not while the user scrolls.
        if abs(measuredWidth - width) > 0.5 {
            measuredWidth = width
            let fitted = stack.systemLayoutSizeFitting(
                CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
                withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
            let size = CGSize(width: width, height: ceil(fitted.height))
            stack.frame = CGRect(origin: .zero, size: size)
            contentSize = size
        }
    }

    override func touchesShouldCancel(in view: UIView) -> Bool {
        var candidate: UIView? = view
        while let item = candidate, item !== self {
            if item is UIControl { return true }
            candidate = item.superview
        }
        return super.touchesShouldCancel(in: view)
    }
}

final class KeyboardViewController: UIInputViewController {
    private var state = KeyboardState()
    private var letterSize = LetterSize.resolve(UserDefaults.standard.string(forKey: LetterSize.storageKey))
    private var renderCache = KeyboardRenderCache()
    private var lastReturnType: UIReturnKeyType?
    private var lastFieldPolicy: KeyboardFieldPolicy?
    private var lastCompactSearch: Bool?
    private var contextRefreshPending = false
    private var contextRefreshWork: DispatchWorkItem?
    private var fieldRequestsDark = false
    private var lastKeyEditAt: TimeInterval = 0
    private var settingsBar: UIStackView?
    private var settingsScroll: UIScrollView?
    private var settingsPanel: UIView?
    private var appliedTheme: KeyboardTheme?
    private var geometry = KeyboardGeometry(width: 402, landscape: false)
    private let root = KeyGrid()
    private let callout = KeyCalloutView(frame: .zero)
    private var clipboardButton: UIView?
    private var automaticClipboardPreview = (UserDefaults.standard.object(forKey: "haykeys.clipboard.preview.v3") as? Bool) ?? false
    private var clipboardOffer: ClipboardOffer?
    private var clipboardDocument: UUID?
    private var clipboardSession = ClipboardPreviewSession()
    private var clipboardObservationTimer: Timer?
    private var clipboardHideWork: DispatchWorkItem?
    private var clipboardVisibleSession = false
    private var clipboardRefreshWork: DispatchWorkItem?
    private var clipboardSessionStartedAt: TimeInterval = 0
    private var clipboardSessionDocument: UUID?
    private var suggestionsBar: UIStackView?
    private var suggestionButtons: [UIButton] = []
    private var suggestionLabels: [UILabel] = []
    private var languageSettingsBar: UIStackView?
    private var suggestionWork: DispatchWorkItem?
    private var suggestionPrefix = ""
    private var suggestionPrevious = ""
    private var suggestionRecent: [String] = []
    private var suggestionGeneration: UInt64 = 0
    private let predictionQueue = DispatchQueue(label: "haykeys.predictions", qos: .userInitiated)
    private var predictionTask: DispatchWorkItem?
    private let vocabularyStore = PersonalVocabularyStore.shared
    // Until the word tables are ready, a space skips autocorrection instead of waiting for them.
    private var dictionaryReady = false
    private var learningEnabled = UserDefaults.standard.object(forKey: KeyboardSettings.learningKey) as? Bool ?? false
    private var typedWord = ""
    private var typedDocument: UUID?

    private var activeVocabulary: PersonalVocabulary { learningEnabled ? vocabularyStore.vocabulary : PersonalVocabulary() }
    private func flushLearning() {
        guard learningEnabled else { return }
        // Save in the background, but keep the extension running until the save is done.
        ProcessInfo.processInfo.performExpiringActivity(withReason: "haykeys.vocabulary") { expired in
            if !expired { PersonalVocabularyStore.shared.flush() }
        }
    }
    private func learn(_ word: String, after previous: String, recent: [String] = [], explicit: Bool = false) {
        guard learningEnabled, fieldPolicy.allowsLearning, WordSuggestions.learnableWord(word, explicit: explicit) else { return }
        vocabularyStore.record(word, after: previous, recent: recent)
    }
    private func resetTypedWord() { typedWord = ""; typedDocument = nil }
    private func typeCharacter(_ text: String) {
        // Only track characters typed through our own keys, not pasted text.
        if WordSuggestions.isArmenianWord(text) {
            let document = textDocumentProxy.documentIdentifier
            if typedDocument != document { resetTypedWord() }
            if typedWord.isEmpty, fieldPolicy.allowsLearning { typedDocument = document }
            if typedDocument == document {
                typedWord += text
                if typedWord.count > 32 { resetTypedWord() }
            }
        } else {
            if ["։", ",", ".", "!", "?", ";", ":", "»", "՝"].contains(text) { finishWord() }
            else { resetTypedWord() }
        }
        insert(text)
    }
    private var suggestionDocument: UUID?
    private var completionEnabled = KeyboardSettings.languageFeatureEnabled(stored: UserDefaults.standard.object(forKey: KeyboardSettings.completionKey) as? Bool)
    private var autocorrectionEnabled = KeyboardSettings.languageFeatureEnabled(stored: UserDefaults.standard.object(forKey: KeyboardSettings.autocorrectionKey) as? Bool)
    private var spellingEnabled = KeyboardSettings.languageFeatureEnabled(stored: UserDefaults.standard.object(forKey: KeyboardSettings.spellingKey) as? Bool)
    private var compactSearch: Bool {
        let action = textDocumentProxy.returnKeyType ?? .default
        let type = textDocumentProxy.keyboardType ?? .default
        return action == .search || action == .google || action == .yahoo ||
            (type == .webSearch && action != .send && action != .done)
    }
    private var baseHeight: CGFloat { CGFloat(KeyboardLayout.preferredHeight(for: state.page, geometry: geometry)) }
    private var hasTopAccessory: Bool {
        state.page == .letters && (clipboardButton != nil || suggestionsBar != nil)
    }
    private var contentTop: CGFloat {
        if state.page != .letters { return 8 }
        return CGFloat(geometry.contentTop(hasAccessory: hasTopAccessory, compactSearch: compactSearch))
    }
    private var keyboardHeight: CGFloat {
        if settingsBar != nil { return geometry.landscape ? 240 : 330 }
        if state.page != .letters { return baseHeight }
        return CGFloat(geometry.contentHeight(hasAccessory: hasTopAccessory, compactSearch: compactSearch))
    }
    private var keyRows: [KeyRow] = []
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

    /// Invisible, but not fully transparent: iOS may drop touches on clear points of a keyboard,
    /// and the gaps between keys and the margins beside Shift and Delete must react to touches.
    private static let touchableClear = UIColor(white: 1, alpha: 0.005)

    override func loadView() {
        let keyboardView = SoundInputView(frame: .zero, inputViewStyle: .keyboard)
        keyboardView.allowsSelfSizing = true
        keyboardView.backgroundColor = Self.touchableClear
        keyboardView.isOpaque = false
        inputView = keyboardView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        primaryLanguage = "hy"
        // The same serial queue serves predictions, so the first one runs right after the warm-up.
        predictionQueue.async { [weak self] in
            WordSuggestions.warmUp()
            DispatchQueue.main.async { [weak self] in self?.dictionaryReady = true }
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(extensionHostWillResignActive(_:)),
            name: .NSExtensionHostWillResignActive, object: nil
        )
        NotificationCenter.default.addObserver(self, selector: #selector(clipboardChanged), name: UIPasteboard.changedNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(clipboardChanged), name: UIPasteboard.removedNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(clipboardHostDidBecomeActive), name: .NSExtensionHostDidBecomeActive, object: nil)
        callout.frame = view.bounds
        view.addSubview(callout)
        applyInputTraits()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        applyPreferences(KeyboardPreferences.load())
        savePreferences()
        if learningEnabled { vocabularyStore.load() }
        clipboardVisibleSession = true
        hideClipboard()
        clipboardSession.reset()
        clipboardSessionStartedAt = ProcessInfo.processInfo.systemUptime
        clipboardSessionDocument = textDocumentProxy.documentIdentifier
        applyInputTraits()
        refreshFieldAppearance()
        refresh()
        updateClipboardGeometry()
        scheduleClipboardRefresh()
        scheduleSuggestions()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        clipboardVisibleSession = true
        startClipboardObservation()
        scheduleClipboardRefresh()
        scheduleContextRefresh()
        scheduleSuggestions()
    }

    override func viewWillDisappear(_ animated: Bool) {
        flushLearning()
        resetTypedWord()
        suggestionGeneration &+= 1
        predictionTask?.cancel()
        clipboardVisibleSession = false
        stopClipboardObservation()
        clipboardSessionDocument = nil
        clipboardRefreshWork?.cancel()
        clipboardRefreshWork = nil
        suggestionWork?.cancel()
        hideSuggestions()
        hideClipboard()
        clipboardSession.reset()
        contextRefreshWork?.cancel()
        contextRefreshWork = nil
        contextRefreshPending = false
        closeSettings()
        stopDeleting()
        callout.hide(animated: false)
        doubleSpaceState.reset()
        super.viewWillDisappear(animated)
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        stopDeleting()
        callout.hide(animated: false)
        super.viewWillTransition(to: size, with: coordinator)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard view.bounds.width > 0 else { return }
        if settingsBar == nil, showsGlobe != needsInputModeSwitchKey {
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
        updateClipboardGeometry()
        callout.follow()
    }

    override func textWillChange(_ textInput: UITextInput?) {
        super.textWillChange(textInput)
        scheduleContextRefresh()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        updateReturnAvailability()
        scheduleContextRefresh()
        scheduleSuggestions()
    }

    override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        updateReturnAvailability()
        scheduleContextRefresh()
        scheduleSuggestions()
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
        suggestionGeneration &+= 1
        predictionTask?.cancel()
        hideSuggestions()
        hideClipboard()
        // The clipboard panel is independent of the key rows.
        closeSettings()
        stopDeleting()
        callout.hide(animated: false)
        renderCache.reset()
        lastReturnType = nil
        lastFieldPolicy = nil
        lastCompactSearch = nil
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
        root.spacing = CGFloat(state.page == .letters ? geometry.rowGap : (geometry.landscape ? 5 : 8))
        root.translatesAutoresizingMaskIntoConstraints = false
        root.semanticContentAttribute = .forceLeftToRight
        root.insetsLayoutMarginsFromSafeArea = false
        view.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 6),
            root.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -6)
        ])
        let topInset = root.topAnchor.constraint(equalTo: view.topAnchor, constant: contentTop)
        topInset.isActive = true
        topInsetConstraint = topInset
        let bottomInset = root.bottomAnchor.constraint(
            equalTo: view.bottomAnchor, constant: -CGFloat(geometry.bottomInset)
        )
        bottomInset.isActive = true
        bottomInsetConstraint = bottomInset
        if heightConstraint == nil {
            let constraint = view.heightAnchor.constraint(equalToConstant: keyboardHeight)
            constraint.priority = UILayoutPriority(999)
            constraint.isActive = true
            heightConstraint = constraint
        }

        let visibleRows = KeyboardLayout.visibleRows(for: state.page)
        for (index, values) in visibleRows.enumerated() {
            let row = makeRow()
            if index == visibleRows.count - 1 {
                if state.page == .letters {
                    let key = makeKey(action: .shift, special: true)
                    key.accessibilityLabel = HKText.t("Заглавные буквы")
                    key.accessibilityHint = HKText.t("Двойное нажатие включает Caps Lock")
                    shiftButton = key
                    row.addArrangedSubview(key)
                } else {
                    let next: KeyboardPage = state.page == .numbers ? .symbols : .numbers
                    let key = makeKey(action: .page(next), special: true)
                    key.setTitle(next == .symbols ? "#+=" : "123", for: .normal)
                    key.accessibilityLabel = HKText.t(next == .symbols ? "Символы" : "Цифры")
                    key.titleLabel?.font = .systemFont(ofSize: 18, weight: .medium)
                    row.addArrangedSubview(key)
                }
            }
            for value in values {
                let key = makeKey(action: .insert(value))
                if state.page == .symbols, let alternates = KeyboardLayout.symbolAlternates[value] {
                    // Hold the key to choose a secondary symbol; do not insert its primary value first.
                    key.removeTarget(self, action: #selector(characterPressed(_:)), for: .touchDown)
                    key.addTarget(self, action: #selector(showCallout(_:)), for: .touchDown)
                    key.addTarget(self, action: #selector(keyTapped(_:)), for: .touchUpInside)
                    key.accessibilityHint = HKText.t("Удерживайте") + ": " + alternates.joined(separator: " ")
                    let menu = UIMenu(children: alternates.map { alternate in
                        UIAction(title: alternate) { [weak self] _ in
                            self?.insert(alternate)
                            self?.playKeyClick()
                        }
                    })
                    key.menu = menu
                    key.showsMenuAsPrimaryAction = false
                }
                row.addArrangedSubview(key)
            }
            if index == visibleRows.count - 1 {
                let key = makeKey(action: .backspace, special: true)
                key.setImage(UIImage(systemName: "delete.left"), for: .normal)
                key.accessibilityLabel = HKText.t("Удалить")
                key.accessibilityHint = HKText.t("Удерживайте для удаления с постепенным ускорением")
                row.addArrangedSubview(key)
                row.widenEdgeKeys()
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
        mode.accessibilityLabel = HKText.t(state.page == .letters ? "Цифры и символы" : "Армянские буквы")
        mode.accessibilityHint = HKText.t("Удерживайте для открытия всех настроек HayKeys")
        mode.accessibilityCustomActions = [UIAccessibilityCustomAction(name: HKText.t("Настройки клавиатуры"), target: self, selector: #selector(openAccessibleSettings))]
        let settingsGesture = UILongPressGestureRecognizer(target: self, action: #selector(openSettingsGesture(_:)))
        settingsGesture.minimumPressDuration = 0.35
        settingsGesture.cancelsTouchesInView = true
        mode.addGestureRecognizer(settingsGesture)
        let space = makeKey(action: .space)
        space.accessibilityLabel = HKText.t("Пробел")
        space.accessibilityHint = HKText.t("Двойное нажатие после армянского слова вводит վերջակետ։; удерживайте и двигайте палец для перемещения курсора")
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
        lineBreak.accessibilityLabel = HKText.t("Ввод")
        lineBreak.accessibilityHint = HKText.t("Удерживайте, чтобы скрыть клавиатуру")
        lineBreak.addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(hideKeyboard(_:))))
        returnButton = lineBreak
        bottom.addArrangedSubview(mode)
        if showsGlobe {
            let globe = KeyButton(special: true)
            globe.setImage(UIImage(systemName: "globe"), for: .normal)
            globe.accessibilityLabel = HKText.t("Сменить клавиатуру")
            globe.accessibilityHint = HKText.t("Удерживайте, чтобы открыть список клавиатур")
            globe.addTarget(self, action: #selector(playKeyClick), for: .touchDown)
            globe.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
            bottom.addArrangedSubview(globe)
            globe.widthAnchor.constraint(equalTo: mode.widthAnchor, multiplier: 0.5).isActive = true
            globeButton = globe
            keyButtons.append(globe)
        }
        let settingsKey = KeyButton(special: true)
        settingsKey.setImage(UIImage(systemName: "gearshape"), for: .normal)
        settingsKey.accessibilityLabel = HKText.t("Настройки HayKeys")
        settingsKey.addTarget(self, action: #selector(openSettingsTapped), for: .touchUpInside)
        bottom.addArrangedSubview(settingsKey)
        settingsKey.widthAnchor.constraint(equalTo: mode.widthAnchor, multiplier: 0.48).isActive = true
        keyButtons.append(settingsKey)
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
        updateClipboardGeometry()
        refresh()
        if clipboardVisibleSession { startClipboardObservation(); scheduleClipboardRefresh(); scheduleSuggestions() }
    }

    private func updateGeometry() {
        root.spacing = CGFloat(state.page == .letters ? geometry.rowGap : (geometry.landscape ? 5 : 8))
        bottomInsetConstraint?.constant = -CGFloat(geometry.bottomInset)
        topInsetConstraint?.constant = contentTop
        let rows = KeyboardLayout.visibleRows(for: state.page)
        for (index, row) in keyRows.enumerated() {
            let count = rows[index].count + (index == rows.count - 1 ? 2 : 0)
            let inset = state.page == .letters ? CGFloat(geometry.inset(for: count)) : 0
            row.spacing = CGFloat(geometry.keyGap)
            row.isLayoutMarginsRelativeArrangement = true
            row.insetsLayoutMarginsFromSafeArea = false
            row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: inset, bottom: 0, trailing: inset)
            if index == rows.count - 1 { row.spaceEdgeKeys(geometry, rowGap: root.spacing) }
        }
        bottomRow?.spacing = CGFloat(geometry.keyGap)
        let points = state.page == .letters ? letterSize.points(narrow: geometry.narrow, landscape: geometry.landscape)
            : letterSize.symbolPoints(narrow: geometry.narrow, landscape: geometry.landscape)
        let font = UIFont.systemFont(ofSize: CGFloat(points), weight: .regular)
        for key in keyButtons {
            if case .insert? = key.keyAction { key.titleLabel?.font = font }
        }
    }

    private func makeRow() -> KeyRow {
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
            key.addTarget(self, action: #selector(characterPressed(_:)), for: .touchDown)
        } else {
            key.addTarget(self, action: #selector(keyTapped(_:)), for: .touchUpInside)
        }
        if case .insert = action {
            key.addTarget(self, action: #selector(hideCallout(_:)),
                          for: [.touchDragExit, .touchUpInside, .touchUpOutside, .touchCancel])
        }
        if case .insert(let value) = action, value == "ե" || value == "ւ" {
            key.addTarget(self, action: #selector(showCallout(_:)), for: .touchDown)
            key.alternateText = value == "ե" ? "և" : "ու"
            key.accessibilityHint = HKText.t("Удерживайте") + ": " + (key.alternateText ?? "")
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
        if [.ended, .cancelled].contains(gesture.state), callout.key === gesture.view { callout.hide() }
        guard gesture.state == .began,
              let key = gesture.view as? KeyButton,
              let text = key.alternateText else { return }
        doubleSpaceState.reset()
        let output = state.output(for: text)
        callout.show(output, over: key, held: true)
        typeCharacter(output)
        playKeyClick()
    }

    /// Plain characters are typed on touch down.
    @objc private func characterPressed(_ sender: KeyButton) {
        showCallout(sender) // Before typing, which turns a single Shift off.
        keyTapped(sender)
    }

    @objc private func showCallout(_ sender: KeyButton) {
        guard case .insert(let value)? = sender.keyAction else { return }
        callout.show(state.output(for: value), over: sender)
    }

    @objc private func hideCallout(_ sender: KeyButton) {
        // With two fingers down the pop-up already belongs to the newer key.
        // During a long press it stays until the finger is up.
        guard callout.key === sender, !callout.isHeld else { return }
        callout.hide()
    }

    @objc private func keyTapped(_ sender: KeyButton) {
        guard let action = sender.keyAction else { return }
        switch action {
        case .insert(let text):
            doubleSpaceState.reset()
            typeCharacter(state.output(for: text))
            playKeyClick()
        case .space:
            insertSpace()
            playKeyClick()
        case .lineBreak:
            finishWord()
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
            scheduleSuggestions()
            scheduleClipboardRefresh()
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

    private var fieldPolicy: KeyboardFieldPolicy {
        let supported: Bool
        switch textDocumentProxy.keyboardType ?? .default {
        case .default, .asciiCapable, .twitter, .webSearch: supported = true
        default: supported = false
        }
        return KeyboardFieldPolicy.resolve(supportedText: supported,
            secure: textDocumentProxy.isSecureTextEntry == true, search: compactSearch)
    }

    private var allowsLanguageFeatures: Bool { fieldPolicy.allowsSuggestions }

    private func finishWord() {
        defer { resetTypedWord() }
        guard fieldPolicy.allowsAutomaticReplacement, (textDocumentProxy.selectedText ?? "").isEmpty,
              let before = textDocumentProxy.documentContextBeforeInput else { return }
        if let next = textDocumentProxy.documentContextAfterInput?.first,
           next.unicodeScalars.contains(where: { CharacterSet.letters.contains($0) }) { return }
        let prefix = WordSuggestions.currentPrefix(in: before)
        guard WordSuggestions.isArmenianWord(prefix) else { return }
        let recent = WordSuggestions.recentWords(in: before, prefix: prefix)
        let previous = recent.last ?? ""
        // Only replace the word that this keyboard actually typed in this field.
        // Do not change previously pasted text, selected text, or a word after moving the cursor.
        guard typedDocument == textDocumentProxy.documentIdentifier, typedWord == prefix else { return }
        let correction = dictionaryReady && autocorrectionEnabled && textDocumentProxy.autocorrectionType != .no ? WordSuggestions.automaticCorrection(for: prefix, learned: activeVocabulary) : nil
        if let correction {
            for _ in prefix { textDocumentProxy.deleteBackward() }
            textDocumentProxy.insertText(correction)
        }
        learn(correction ?? prefix, after: previous, recent: recent)
    }

    private func insertSpace() {
        finishWord()
        // Avoid punctuation substitution in URL, email, numeric and other special fields.
        guard !compactSearch, (textDocumentProxy.keyboardType ?? .default) == .default else {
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
        updateReturnAvailability()
        scheduleSuggestions()
        if previousShift != state.shift { refresh() }
    }

    // Only observe while this keyboard is visible. Poll metadata, not contents,
    // because pasteboard notifications from another process are not guaranteed.
    private var canObserveClipboard: Bool {
        clipboardVisibleSession && automaticClipboardPreview && hasFullAccess &&
        settingsBar == nil && !compactSearch && state.page == .letters &&
        view.window != nil && textDocumentProxy.isSecureTextEntry != true
    }

    private func startClipboardObservation() {
        guard clipboardObservationTimer == nil, clipboardVisibleSession, automaticClipboardPreview, hasFullAccess, settingsBar == nil else { return }
        let timer = Timer(timeInterval: 0.6, repeats: true) { [weak self] timer in
            guard let self else { timer.invalidate(); return }
            self.observeClipboardRevision()
        }
        clipboardObservationTimer = timer
        RunLoop.main.add(timer, forMode: .default)
    }

    private func stopClipboardObservation() {
        clipboardObservationTimer?.invalidate()
        clipboardObservationTimer = nil
    }

    private func observeClipboardRevision() {
        // Leave the main typing path alone. A fresh copy will be detected once idle.
        guard ProcessInfo.processInfo.systemUptime - lastKeyEditAt >= 0.2,
              canObserveClipboard else { return }
        let board = UIPasteboard.general
        if clipboardSession.observe(board.changeCount) {
            hideClipboard()
            clipboardSessionStartedAt = ProcessInfo.processInfo.systemUptime
            scheduleClipboardRefresh()
            scheduleSuggestions()
        } else if clipboardSession.needsRead, clipboardRefreshWork == nil,
                  board.hasStrings || board.hasURLs {
            // Metadata can arrive after the revision changes, or a copy can race a read.
            guard WordSuggestions.currentPrefix(in: textDocumentProxy.documentContextBeforeInput).isEmpty else { return }
            clipboardSessionStartedAt = ProcessInfo.processInfo.systemUptime
            scheduleClipboardRefresh()
        }
    }

    @objc private func clipboardChanged() {
        DispatchQueue.main.async { [weak self] in self?.observeClipboardRevision() }
    }

    @objc private func clipboardHostDidBecomeActive() {
        guard clipboardVisibleSession else { return }
        startClipboardObservation()
        observeClipboardRevision()
        // Resume an interrupted check without repeatedly requesting access to the same item.
        scheduleClipboardRefresh()
        scheduleContextRefresh()
        scheduleSuggestions()
    }

    private func scheduleClipboardRefresh(attempt: Int = 0) {
        clipboardRefreshWork?.cancel()
        guard clipboardVisibleSession, automaticClipboardPreview else { return }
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
        guard clipboardVisibleSession, automaticClipboardPreview, hasFullAccess,
              settingsBar == nil, !compactSearch, state.page == .letters,
              textDocumentProxy.isSecureTextEntry != true else {
            hideClipboard(); return
        }
        guard view.window != nil else {
            if attempt < 3 { scheduleClipboardRefresh(attempt: attempt + 1) }
            return
        }
        // A new copy can replace next-word predictions, but not a word being typed.
        guard WordSuggestions.currentPrefix(in: textDocumentProxy.documentContextBeforeInput).isEmpty else { return }
        let board = UIPasteboard.general
        let change = board.changeCount
        let document = textDocumentProxy.documentIdentifier
        _ = clipboardSession.observe(change)
        if clipboardButton != nil, clipboardOffer?.changeCount == change, clipboardDocument == document { return }
        hideClipboard()
        // Type metadata may become visible later; do not mark it as a failed value read.
        guard board.hasStrings || board.hasURLs else { return }
        if clipboardSession.beginRead(change) {
            let value = readClipboard(board)
            clipboardSession.completeRead(value, requested: change, current: board.changeCount)
        }
        // No placeholder or paste button if actual text is unavailable.
        guard let offer = clipboardSession.offer, offer.changeCount == board.changeCount,
              clipboardVisibleSession, automaticClipboardPreview, hasFullAccess,
              settingsBar == nil, !compactSearch, state.page == .letters,
              textDocumentProxy.documentIdentifier == document,
              textDocumentProxy.isSecureTextEntry != true,
              lastKeyEditAt < clipboardSessionStartedAt else { return }
        clipboardOffer = offer
        clipboardDocument = document
        let button = UIButton(type: .system)
        let title = UILabel()
        title.text = offer.title
        title.font = .systemFont(ofSize: geometry.landscape ? 13 : 16)
        title.textAlignment = .center
        title.lineBreakMode = .byTruncatingTail
        title.textColor = resolvedTheme == .dark ? .white : .black
        let subtitle = UILabel()
        subtitle.text = HKText.t("Вставить из буфера")
        subtitle.font = .systemFont(ofSize: geometry.landscape ? 10 : 12)
        subtitle.textAlignment = .center
        subtitle.textColor = resolvedTheme == .dark ? UIColor(white: 0.62, alpha: 1) : .gray
        let labels = UIStackView(arrangedSubviews: [title, subtitle])
        labels.axis = .vertical
        labels.spacing = 1
        labels.isUserInteractionEnabled = false
        labels.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(labels)
        NSLayoutConstraint.activate([
            labels.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 12),
            labels.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -12),
            labels.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            labels.topAnchor.constraint(greaterThanOrEqualTo: button.topAnchor),
            labels.bottomAnchor.constraint(lessThanOrEqualTo: button.bottomAnchor)
        ])
        // Match the unobtrusive separators of the system paste suggestion.
        for isLeading in [true, false] {
            let divider = UIView()
            divider.backgroundColor = resolvedTheme == .dark ? UIColor(white: 1, alpha: 0.12) : UIColor(white: 0, alpha: 0.12)
            divider.isUserInteractionEnabled = false
            divider.translatesAutoresizingMaskIntoConstraints = false
            button.addSubview(divider)
            NSLayoutConstraint.activate([
                isLeading ? divider.leadingAnchor.constraint(equalTo: button.leadingAnchor) : divider.trailingAnchor.constraint(equalTo: button.trailingAnchor),
                divider.centerYAnchor.constraint(equalTo: button.centerYAnchor),
                divider.widthAnchor.constraint(equalToConstant: 1 / max(1, traitCollection.displayScale)),
                divider.heightAnchor.constraint(equalToConstant: 24)
            ])
        }
        button.accessibilityLabel = HKText.t("Вставить из буфера") + ": " + offer.title
        button.addTarget(self, action: #selector(pasteClipboard), for: .touchUpInside)
        installClipboardPanel(button)
    }

    private func scheduleSuggestions() {
        suggestionWork?.cancel()
        predictionTask?.cancel()
        suggestionGeneration &+= 1
        guard settingsBar == nil else { return }
        guard completionEnabled || spellingEnabled || autocorrectionEnabled else { hideSuggestions(); return }
        let work = DispatchWorkItem { [weak self] in self?.refreshSuggestions() }
        suggestionWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.020, execute: work)
    }

    private func hideSuggestions(updateGeometry: Bool = true) {
        suggestionsBar?.removeFromSuperview()
        suggestionsBar = nil
        suggestionButtons.removeAll(keepingCapacity: true)
        suggestionLabels.removeAll(keepingCapacity: true)
        suggestionPrefix = ""
        suggestionPrevious = ""
        suggestionRecent = []
        suggestionDocument = nil
        if updateGeometry { updateClipboardGeometry() }
    }

    private func refreshSuggestions() {
        guard clipboardVisibleSession, view.window != nil, settingsBar == nil,
              state.page == .letters, completionEnabled || spellingEnabled || autocorrectionEnabled,
              allowsLanguageFeatures else {
            hideSuggestions(); return
        }
        let context = textDocumentProxy.documentContextBeforeInput
        let prefix = WordSuggestions.currentPrefix(in: context)
        let recent = WordSuggestions.recentWords(in: context, prefix: prefix)
        let previous = recent.last ?? ""
        let policy = fieldPolicy
        guard policy.showsSuggestions(prefix: prefix, recent: recent) else { hideSuggestions(); return }
        if prefix.isEmpty && clipboardButton != nil { hideSuggestions(); return }
        let document = textDocumentProxy.documentIdentifier
        if suggestionsBar != nil, prefix == suggestionPrefix, recent == suggestionRecent, document == suggestionDocument { return }
        let vocabulary = activeVocabulary
        let completion = completionEnabled, spelling = spellingEnabled, autocorrection = autocorrectionEnabled
        let generation = suggestionGeneration
        let work = DispatchWorkItem { [weak self] in
            let candidates = WordSuggestions.presentation(prefix: prefix, completion: completion, spelling: spelling, autocorrection: autocorrection, learned: vocabulary, previous: previous, recent: recent)
            DispatchQueue.main.async { [weak self] in
                guard let self, self.suggestionGeneration == generation, self.clipboardVisibleSession,
                      self.settingsBar == nil, self.state.page == .letters, self.fieldPolicy == policy,
                      self.view.window != nil, self.textDocumentProxy.documentIdentifier == document else { return }
                let current = self.textDocumentProxy.documentContextBeforeInput
                guard WordSuggestions.currentPrefix(in: current) == prefix,
                      WordSuggestions.recentWords(in: current, prefix: prefix) == recent,
                      !(prefix.isEmpty && self.clipboardButton != nil) else { return }
                self.renderSuggestions(candidates, prefix: prefix, previous: previous, recent: recent, document: document)
            }
        }
        predictionTask?.cancel()
        predictionTask = work
        predictionQueue.async(execute: work)
    }

    private func renderSuggestions(_ candidates: [WordSuggestions.DisplayCandidate], prefix: String, previous: String, recent: [String], document: UUID) {
        // Do not change a candidate beneath a finger during an active tap.
        if suggestionButtons.contains(where: { $0.isTracking }) { scheduleSuggestions(); return }
        guard !candidates.isEmpty else { hideSuggestions(); return }
        if suggestionsBar == nil {
            let bar = UIStackView()
            bar.axis = .horizontal
            bar.distribution = .fillEqually
            bar.spacing = 0
            for index in 0..<3 {
                let button = UIButton(type: .system)
                button.clipsToBounds = true
                let label = UILabel()
                label.textAlignment = .center
                label.numberOfLines = 1
                label.lineBreakMode = .byTruncatingTail
                label.adjustsFontSizeToFitWidth = false
                label.isUserInteractionEnabled = false
                label.isAccessibilityElement = false
                label.translatesAutoresizingMaskIntoConstraints = false
                label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
                button.addSubview(label)
                NSLayoutConstraint.activate([
                    label.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 9),
                    label.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -9),
                    label.centerYAnchor.constraint(equalTo: button.centerYAnchor)
                ])
                if index > 0 {
                    let divider = UIView()
                    divider.backgroundColor = resolvedTheme == .dark ? UIColor(white: 1, alpha: 0.25) : UIColor(white: 0, alpha: 0.22)
                    divider.isUserInteractionEnabled = false
                    divider.translatesAutoresizingMaskIntoConstraints = false
                    button.addSubview(divider)
                    NSLayoutConstraint.activate([
                        divider.leadingAnchor.constraint(equalTo: button.leadingAnchor),
                        divider.centerYAnchor.constraint(equalTo: button.centerYAnchor),
                        divider.widthAnchor.constraint(equalToConstant: 1 / max(traitCollection.displayScale, 1)),
                        divider.heightAnchor.constraint(equalToConstant: 24)
                    ])
                }
                button.addTarget(self, action: #selector(selectSuggestion(_:)), for: .touchUpInside)
                bar.addArrangedSubview(button)
                suggestionButtons.append(button)
                suggestionLabels.append(label)
            }
            suggestionsBar = bar
            bar.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(bar)
            NSLayoutConstraint.activate([
                bar.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 6),
                bar.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -6),
                bar.topAnchor.constraint(equalTo: view.topAnchor),
                bar.heightAnchor.constraint(equalToConstant: CGFloat(geometry.accessoryHeight))
            ])
        }
        let foreground = resolvedTheme == .dark ? UIColor(white: 0.83, alpha: 1) : UIColor(white: 0.18, alpha: 1)
        for index in suggestionButtons.indices {
            let entry = index < candidates.count ? candidates[index] : WordSuggestions.DisplayCandidate(word: "", role: .ordinary)
            let button = suggestionButtons[index], label = suggestionLabels[index]
            let literal = entry.role == .literalMisspelling || entry.role == .possibleMisspelling
            let correction = entry.role == .correction || entry.role == .possibleCorrection
            button.accessibilityIdentifier = entry.word
            button.isEnabled = !entry.word.isEmpty
            button.isAccessibilityElement = !entry.word.isEmpty
            button.accessibilityLabel = entry.title
            button.accessibilityHint = literal ? HKText.t("Оставить исходное слово") : (correction ? HKText.t("Исправить слово") : nil)
            label.textColor = foreground
            let font = UIFont.systemFont(ofSize: 16, weight: correction ? .semibold : .regular)
            if label.font != font { label.font = font }
            if label.text != entry.title { label.text = entry.title }
        }
        suggestionPrefix = prefix
        suggestionPrevious = previous
        suggestionRecent = recent
        suggestionDocument = document
        hideClipboard()
        updateClipboardGeometry()
    }

    @objc private func selectSuggestion(_ sender: UIButton) {
        guard allowsLanguageFeatures, let candidate = sender.accessibilityIdentifier, !candidate.isEmpty, suggestionDocument == textDocumentProxy.documentIdentifier,
              WordSuggestions.currentPrefix(in: textDocumentProxy.documentContextBeforeInput) == suggestionPrefix,
              WordSuggestions.recentWords(in: textDocumentProxy.documentContextBeforeInput, prefix: suggestionPrefix) == suggestionRecent,
              (textDocumentProxy.selectedText ?? "").isEmpty else { hideSuggestions(); return }
        // Do not replace text in the middle of an existing word.
        if let next = textDocumentProxy.documentContextAfterInput?.first,
           WordSuggestions.isArmenianWord(String(next)) { hideSuggestions(); return }
        let prefix = suggestionPrefix
        let previous = suggestionPrevious
        learn(candidate, after: previous, recent: suggestionRecent, explicit: true)
        resetTypedWord()
        doubleSpaceState.reset()
        if candidate.lowercased().hasPrefix(prefix.lowercased()), candidate.count >= prefix.count {
            insert(String(candidate.dropFirst(prefix.count)) + " ")
        } else {
            for _ in prefix { textDocumentProxy.deleteBackward() }
            insert(candidate + " ")
        }
        // Keep the vertical budget stable until the next result arrives.
        playKeyClick()
    }

    private func installClipboardPanel(_ panel: UIView) {
        hideSuggestions(updateGeometry: false)
        panel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(panel)
        clipboardButton = panel
        NSLayoutConstraint.activate([
            panel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            panel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            panel.topAnchor.constraint(equalTo: view.topAnchor),
            panel.heightAnchor.constraint(equalToConstant: CGFloat(geometry.accessoryHeight))
        ])
        updateClipboardGeometry()
    }

    // Read only one representation per attempt to avoid duplicate permission requests.
    private func readClipboard(_ board: UIPasteboard) -> String? {
        if board.hasStrings {
            return board.strings?.first(where: { ClipboardPreview.title(for: $0) != nil })
        }
        if board.hasURLs { return board.url?.absoluteString }
        return nil
    }

    private func updateClipboardGeometry() {
        let top = contentTop, height = keyboardHeight
        if let c = topInsetConstraint, abs(c.constant - top) > 0.5 { c.constant = top }
        if let c = heightConstraint, abs(c.constant - height) > 0.5 { c.constant = height }
    }

    private func hideClipboard() {
        clipboardHideWork?.cancel()
        clipboardHideWork = nil
        clipboardOffer = nil
        clipboardDocument = nil
        guard let button = clipboardButton else { return }
        button.removeFromSuperview()
        clipboardButton = nil
        updateClipboardGeometry()
    }

    private func deferClipboardHide() {
        guard clipboardButton != nil else { return }
        clipboardHideWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            if let offer = self.clipboardOffer { self.clipboardSession.consume(offer.changeCount) }
            self.hideClipboard()
        }
        clipboardHideWork = work
        // Keep key positions stable during a burst of typing.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7, execute: work)
    }

    @objc private func pasteClipboard() {
        guard automaticClipboardPreview, hasFullAccess, clipboardVisibleSession, !compactSearch,
              textDocumentProxy.isSecureTextEntry != true,
              clipboardDocument == textDocumentProxy.documentIdentifier,
              let offer = clipboardOffer else { hideClipboard(); return }
        let change = UIPasteboard.general.changeCount
        guard let value = offer.insertionText(currentChange: change) else {
            // Do not paste a new clipboard value behind an old preview.
            _ = clipboardSession.observe(change)
            hideClipboard()
            scheduleSuggestions()
            clipboardSessionStartedAt = ProcessInfo.processInfo.systemUptime
            scheduleClipboardRefresh()
            return
        }
        doubleSpaceState.reset()
        resetTypedWord()
        hideClipboard()
        clipboardSession.consume(change)
        insert(value)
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

    @objc private func openSettingsTapped() { openSettings() }

    private func openSettings() {
        guard settingsBar == nil else { return }
        contextRefreshWork?.cancel()
        contextRefreshWork = nil
        contextRefreshPending = false
        suggestionWork?.cancel()
        suggestionGeneration &+= 1
        predictionTask?.cancel()
        hideSuggestions()
        hideClipboard()
        stopClipboardObservation()
        stopDeleting()
        callout.hide(animated: false)
        doubleSpaceState.reset()
        if state.page != .letters {
            state.selectPage(.letters)
            buildKeyboard()
        }
        guard bottomRow != nil else { return }
        let sizes = LetterSize.allCases
        let control = UISegmentedControl(items: sizes.map(\.shortTitle))
        control.selectedSegmentIndex = sizes.firstIndex(of: letterSize) ?? 1
        control.accessibilityLabel = HKText.t("Размер букв")
        control.addTarget(self, action: #selector(changeLetterSize(_:)), for: .valueChanged)
        let done = UIButton(type: .system)
        done.setTitle(HKText.t("Готово"), for: .normal)
        done.addTarget(self, action: #selector(closeSettings), for: .touchUpInside)
        let heading = UILabel()
        heading.text = HKText.t("Настройки HayKeys")
        heading.font = .boldSystemFont(ofSize: 15)
        heading.textColor = .label
        let header = UIStackView(arrangedSubviews: [heading, done])
        header.distribution = .fill
        header.alignment = .center
        header.spacing = 8
        heading.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        done.setContentCompressionResistancePriority(.required, for: .horizontal)
        let sizeLabel = UILabel()
        sizeLabel.text = HKText.t("Размер букв")
        sizeLabel.font = .systemFont(ofSize: 13)
        sizeLabel.textColor = .label
        let sizeRow = UIStackView(arrangedSubviews: [sizeLabel, control])
        sizeRow.spacing = 8
        sizeLabel.numberOfLines = 2
        sizeLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        control.setContentCompressionResistancePriority(.required, for: .horizontal)
        sizeRow.alignment = .center
        control.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let bar = UIStackView(arrangedSubviews: [sizeRow])
        bar.axis = .vertical
        bar.distribution = .fill
        bar.spacing = 0
        bar.isLayoutMarginsRelativeArrangement = true
        bar.insetsLayoutMarginsFromSafeArea = false
        bar.backgroundColor = .clear
        bar.layoutMargins = UIEdgeInsets(top: 2, left: 2, bottom: 4, right: 8)
        let entries: [(String, Bool, Selector)] = [
            (HKText.t("Подсказки слов"), completionEnabled, #selector(setCompletion(_:))),
            (HKText.t("Правописание"), spellingEnabled, #selector(setSpelling(_:))),
            (HKText.t("Автокоррекция"), autocorrectionEnabled, #selector(setAutocorrection(_:))),
            (HKText.t("Звук клавиш"), (inputView as? SoundInputView)?.clicksEnabled ?? true, #selector(setSound(_:))),
            (HKText.t("Предпросмотр буфера"), automaticClipboardPreview, #selector(setClipboardPreview(_:))),
            (HKText.t("Обучение словам"), learningEnabled, #selector(setLearning(_:)))
        ]
        for (title, enabled, selector) in entries {
            let label = UILabel()
            label.text = title
            label.font = .systemFont(ofSize: 14)
            label.textColor = .label
            let toggle = UISwitch()
            toggle.isOn = enabled
            toggle.accessibilityLabel = title
            toggle.addTarget(self, action: selector, for: .valueChanged)
            label.numberOfLines = 2
            label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            toggle.setContentCompressionResistancePriority(.required, for: .horizontal)
            // The rendered switch can extend beyond its intrinsic size on newer iOS.
            // Reserve its full natural width plus a safety margin inside the scroll view.
            let switchSlot = UIView()
            toggle.translatesAutoresizingMaskIntoConstraints = false
            switchSlot.addSubview(toggle)
            NSLayoutConstraint.activate([
                switchSlot.widthAnchor.constraint(equalToConstant: max(76, toggle.intrinsicContentSize.width + 16)),
                switchSlot.heightAnchor.constraint(equalToConstant: max(36, toggle.intrinsicContentSize.height + 4)),
                toggle.centerXAnchor.constraint(equalTo: switchSlot.centerXAnchor),
                toggle.centerYAnchor.constraint(equalTo: switchSlot.centerYAnchor)
            ])
            let row = UIStackView(arrangedSubviews: [label, switchSlot])
            row.alignment = .center
            row.spacing = 8
            row.distribution = .fill
            bar.addArrangedSubview(row)
        }
        let learningNote = UILabel()
        learningNote.text = HKText.t("Для оценки обучения рекомендуем 10 дней использования. Отключить его можно в любой момент.")
        learningNote.font = .systemFont(ofSize: 12)
        learningNote.textColor = .secondaryLabel
        learningNote.numberOfLines = 0
        bar.addArrangedSubview(learningNote)
        let resetLearning = UIButton(type: .system)
        resetLearning.setTitle(HKText.t("Очистить личный словарь"), for: .normal)
        resetLearning.addTarget(self, action: #selector(clearLearning(_:)), for: .touchUpInside)
        resetLearning.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        resetLearning.titleLabel?.font = .systemFont(ofSize: 13)
        resetLearning.titleLabel?.numberOfLines = 2
        resetLearning.titleLabel?.textAlignment = .center
        bar.spacing = 4
        bar.layoutMargins = UIEdgeInsets(top: 4, left: 2, bottom: 12, right: 8)
        for row in bar.arrangedSubviews { row.heightAnchor.constraint(greaterThanOrEqualToConstant: 36).isActive = true }
        bar.addArrangedSubview(resetLearning)
        let scroll = SettingsScrollView()
        scroll.backgroundColor = .clear
        scroll.isScrollEnabled = true
        scroll.alwaysBounceVertical = false
        scroll.keyboardDismissMode = .none
        scroll.alwaysBounceHorizontal = false
        scroll.isDirectionalLockEnabled = true
        scroll.canCancelContentTouches = true
        scroll.delaysContentTouches = true
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.showsVerticalScrollIndicator = true
        scroll.clipsToBounds = true
        scroll.overrideUserInterfaceStyle = resolvedTheme == .dark ? .dark : .light
        scroll.translatesAutoresizingMaskIntoConstraints = false
        bar.translatesAutoresizingMaskIntoConstraints = true
        bar.setContentHuggingPriority(.required, for: .vertical)
        bar.setContentCompressionResistancePriority(.required, for: .vertical)
        let panel = UIView()
        panel.backgroundColor = .clear
        panel.overrideUserInterfaceStyle = resolvedTheme == .dark ? .dark : .light
        panel.translatesAutoresizingMaskIntoConstraints = false
        header.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(panel)
        panel.addSubview(header)
        panel.addSubview(scroll)
        scroll.installContent(bar)
        NSLayoutConstraint.activate([
            panel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 14),
            panel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -14),
            panel.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            panel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -4),
            header.leadingAnchor.constraint(equalTo: panel.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            header.topAnchor.constraint(equalTo: panel.topAnchor, constant: 4),
            header.heightAnchor.constraint(equalToConstant: 34),
            scroll.leadingAnchor.constraint(equalTo: panel.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 2),
            scroll.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -8)
        ])
        settingsScroll = scroll
        settingsPanel = panel
        settingsBar = bar
        updateClipboardGeometry()
        root.isHidden = true
        root.isUserInteractionEnabled = false
        root.accessibilityElementsHidden = true
        UIAccessibility.post(notification: .layoutChanged, argument: heading)
    }

    private func applyPreferences(_ value: KeyboardPreferences) {
        if let learning = value.learning, learning != learningEnabled {
            flushLearning()
            learningEnabled = learning
            resetTypedWord()
        }
        completionEnabled = value.completion
        spellingEnabled = value.spelling
        autocorrectionEnabled = value.autocorrection
        (inputView as? SoundInputView)?.clicksEnabled = value.sound
        automaticClipboardPreview = value.clipboard
        letterSize = LetterSize.resolve(value.size)
        if isViewLoaded { updateGeometry(); updateClipboardGeometry() }
    }

    private func savePreferences() {
        KeyboardPreferences(completion: completionEnabled, spelling: spellingEnabled,
                            autocorrection: autocorrectionEnabled, sound: (inputView as? SoundInputView)?.clicksEnabled ?? true,
                            clipboard: automaticClipboardPreview, size: letterSize.rawValue, learning: learningEnabled).save()
    }

    @objc private func setLearning(_ sender: UISwitch) {
        flushLearning()
        learningEnabled = sender.isOn
        if learningEnabled { vocabularyStore.load() }
        savePreferences()
        resetTypedWord()
    }
    @objc private func clearLearning(_ sender: UIButton) {
        vocabularyStore.clear()
        resetTypedWord()
        sender.setTitle(HKText.t("Личный словарь очищен ✓"), for: .normal)
    }
    @objc private func setCompletion(_ sender: UISwitch) {
        completionEnabled = sender.isOn; savePreferences()
    }
    @objc private func setSpelling(_ sender: UISwitch) {
        spellingEnabled = sender.isOn; savePreferences()
    }
    @objc private func setAutocorrection(_ sender: UISwitch) {
        autocorrectionEnabled = sender.isOn; savePreferences()
    }
    @objc private func setSound(_ sender: UISwitch) {
        (inputView as? SoundInputView)?.clicksEnabled = sender.isOn; savePreferences()
    }
    @objc private func setClipboardPreview(_ sender: UISwitch) {
        automaticClipboardPreview = sender.isOn; savePreferences()
        clipboardSession.reset()
        if !sender.isOn { stopClipboardObservation(); hideClipboard() }
        else { clipboardSessionStartedAt = ProcessInfo.processInfo.systemUptime }
    }

    @objc private func changeLetterSize(_ control: UISegmentedControl) {
        guard LetterSize.allCases.indices.contains(control.selectedSegmentIndex) else { return }
        letterSize = LetterSize.allCases[control.selectedSegmentIndex]
        savePreferences(); updateGeometry()
    }

    @objc private func closeSettings() {
        guard let bar = settingsBar else { return }
        bar.removeFromSuperview()
        settingsPanel?.removeFromSuperview()
        settingsPanel = nil
        settingsScroll = nil
        root.isHidden = false
        root.isUserInteractionEnabled = true
        root.accessibilityElementsHidden = false
        languageSettingsBar?.removeFromSuperview()
        languageSettingsBar = nil
        keyRows.last?.alpha = 1
        settingsBar = nil
        view.setNeedsLayout()
        updateClipboardGeometry()
        bottomRow?.alpha = 1
        bottomRow?.isUserInteractionEnabled = true
        bottomRow?.accessibilityElementsHidden = false
        for row in keyRows { row.isUserInteractionEnabled = true; row.accessibilityElementsHidden = false }
        if clipboardVisibleSession {
            scheduleContextRefresh()
            startClipboardObservation()
            observeClipboardRevision()
            scheduleClipboardRefresh()
            scheduleSuggestions()
        }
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
        let policy = fieldPolicy
        let search = compactSearch
        if lastFieldPolicy != policy || lastCompactSearch != search {
            lastFieldPolicy = policy
            lastCompactSearch = search
            suggestionGeneration &+= 1
            predictionTask?.cancel()
            hideSuggestions(updateGeometry: false)
            if search || policy == .restricted { hideClipboard(); resetTypedWord() }
            updateClipboardGeometry()
            scheduleSuggestions()
        }
        updateReturnAvailability()
    }

    private func updateReturnAvailability() {
        guard let button = returnButton else { return }
        let action = textDocumentProxy.returnKeyType ?? .default
        let search = [.search, .google, .yahoo].contains(action)
        let automatically = textDocumentProxy.enablesReturnKeyAutomatically == true
        let enabled = KeyboardFieldPolicy.returnEnabled(isSearchAction: search,
            automatically: automatically, hasText: !(search || automatically) || textDocumentProxy.hasText)
        if button.isEnabled != enabled { button.isEnabled = enabled }
    }

    private func refresh() {
        guard isViewLoaded else { return }
        let theme = resolvedTheme
        appliedTheme = theme
        let changes = renderCache.update(KeyboardRenderSnapshot(page: state.page, shift: state.shift, theme: theme))
        let dark = theme == .dark
        if changes.colors {
            view.backgroundColor = Self.touchableClear
            settingsPanel?.overrideUserInterfaceStyle = dark ? .dark : .light
            settingsScroll?.overrideUserInterfaceStyle = dark ? .dark : .light
        }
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
                HKText.t(state.shift == .once ? "Одна заглавная буква" : "Строчные буквы")
            shiftButton?.updateColors()
        }
        if changes.colors {
            spaceLanguageLabel?.textColor = (dark ? UIColor.white : UIColor.black).withAlphaComponent(0.28)
            if suggestionsBar != nil { hideSuggestions(); scheduleSuggestions() }
        }
    }

    private func updateReturnLabel(_ returnType: UIReturnKeyType) {
        let title: String?
        switch returnType {
        case .go: title = "Գնալ"
        case .search, .google, .yahoo: title = nil
        case .send: title = "Ուղարկել"
        case .done: title = "Պատրաստ"
        case .next: title = "Հաջորդ"
        default: title = nil
        }
        returnButton?.setTitle(title, for: .normal)
        let icon = [.search, .google, .yahoo].contains(returnType) ? "magnifyingglass" : "return"
        returnButton?.setImage(title == nil ? UIImage(systemName: icon) : nil, for: .normal)
    }

    private func scheduleContextRefresh() {
        // Coalesce host callbacks; never fetch field traits for every character.
        guard settingsBar == nil, !contextRefreshPending else { return }
        contextRefreshPending = true
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.contextRefreshPending = false
            self.contextRefreshWork = nil
            guard self.isViewLoaded, self.view.window != nil, self.settingsBar == nil else { return }
            self.applyInputTraits()
            self.refreshFieldAppearance()
            let document = self.textDocumentProxy.documentIdentifier
            if self.clipboardVisibleSession, self.clipboardSessionDocument != document {
                self.clipboardSessionDocument = document
                if self.typedDocument != document { self.resetTypedWord() }
                self.hideClipboard()
                self.clipboardSessionStartedAt = ProcessInfo.processInfo.systemUptime
                self.scheduleClipboardRefresh()
                self.scheduleSuggestions()
            }
            if self.clipboardButton != nil,
               (!self.automaticClipboardPreview || !self.hasFullAccess ||
                self.clipboardDocument != self.textDocumentProxy.documentIdentifier ||
                self.textDocumentProxy.isSecureTextEntry == true) {
                self.hideClipboard()
                self.scheduleSuggestions()
            }
            self.refresh()
            // Some hosts publish the initial text context after the first callback.
            // Retry once after traits settle if no candidate panel was rendered.
            if self.suggestionsBar == nil && self.clipboardButton == nil { self.scheduleSuggestions() }
        }
        contextRefreshWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: work)
    }

    @objc private func startDeleting() {
        doubleSpaceState.reset()
        stopDeleting()
        let session = deleteRepeat.begin()
        deleteDocumentIdentifier = textDocumentProxy.documentIdentifier
        guard deleteOneCharacter() else { stopDeleting(); return }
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
            guard self.deleteOneCharacter() else { self.stopDeleting(); return }
            if let nextDelay = self.deleteRepeat.delayAfterRepeat(session: session) {
                self.scheduleDeletion(after: nextDelay, session: session)
            }
        }
        deleteTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    @discardableResult private func deleteOneCharacter() -> Bool {
        let proxy = textDocumentProxy
        let before = proxy.documentContextBeforeInput
        let selected = proxy.selectedText
        guard BackspaceAvailability.canDelete(before: before, selection: selected, hasText: before == nil && proxy.hasText) else { return false }
        if !(selected ?? "").isEmpty { resetTypedWord() }
        else if !typedWord.isEmpty { typedWord.removeLast() } else { resetTypedWord() }
        deferClipboardHide()
        lastKeyEditAt = ProcessInfo.processInfo.systemUptime
        proxy.deleteBackward()
        updateReturnAvailability()
        scheduleSuggestions()
        playKeyClick()
        return true
    }

    @objc private func stopDeleting() {
        deleteRepeat.cancel()
        deleteTimer?.invalidate()
        deleteTimer = nil
        deleteDocumentIdentifier = nil
    }

    @objc private func extensionHostWillResignActive(_ notification: Notification) {
        flushLearning()
        // A paste permission alert can temporarily deactivate the host.
        // Only viewWillDisappear ends the visible keyboard session.
        clipboardRefreshWork?.cancel()
        clipboardRefreshWork = nil
        stopClipboardObservation()
        stopDeleting()
        callout.hide(animated: false)
    }

    @objc private func hideKeyboard(_ gesture: UILongPressGestureRecognizer) {
        if gesture.state == .began { dismissKeyboard() }
    }

    @objc private func moveCursor(_ gesture: UILongPressGestureRecognizer) {
        let x = gesture.location(in: view).x
        switch gesture.state {
        case .began:
            resetTypedWord()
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
