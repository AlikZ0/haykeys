import UIKit

enum KeyAction {
    case insert(String)
    case shift
    case backspace
    case page(KeyboardPage)
    case space
    case lineBreak
    case dismiss
}

final class KeyButton: UIButton {
    var keyAction: KeyAction?
    var alternateText: String?
    var isSpecial = false
    var isActive = false
    var isDark = false

    override var isHighlighted: Bool {
        didSet { if isHighlighted != oldValue { updateBackground() } }
    }

    init(action: KeyAction? = nil, special: Bool = false) {
        keyAction = action
        isSpecial = special
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        layer.cornerRadius = 8
        layer.cornerCurve = .continuous
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOffset = CGSize(width: 0, height: 1)
        layer.shadowOpacity = 0.12
        layer.shadowRadius = 0.25
        titleLabel?.font = .systemFont(ofSize: 24, weight: .medium)
        titleLabel?.adjustsFontSizeToFitWidth = true
        titleLabel?.minimumScaleFactor = 0.82
        titleLabel?.lineBreakMode = .byClipping
        contentEdgeInsets = UIEdgeInsets(top: 1, left: 1, bottom: 1, right: 1)
        accessibilityTraits = .keyboardKey
        imageView?.contentMode = .scaleAspectFit
        setPreferredSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: 21, weight: .regular), forImageIn: .normal)
        updateColors()
    }

    required init?(coder: NSCoder) {
        fatalError("Use init(action:special:)")
    }

    override func accessibilityActivate() -> Bool {
        if case .backspace? = keyAction {
            sendActions(for: .touchDown)
            sendActions(for: .touchUpInside)
            return true
        }
        if case .insert(let value)? = keyAction, value != "ե" && value != "ւ" {
            sendActions(for: .touchDown)
            return true
        }
        return super.accessibilityActivate()
    }

    func updateColors() {
        let foreground: UIColor = isActive ? .black : (isDark ? .white : .black)
        updateBackground()
        layer.shadowOpacity = isDark ? 0 : 0.12
        setTitleColor(foreground, for: .normal)
        tintColor = foreground
    }

    private func updateBackground() {
        let regular = isDark ? UIColor(white: 0.29, alpha: 0.88) : .white
        let special = isDark ? UIColor(white: 0.21, alpha: 0.88) : .white
        let pressed = isDark ? UIColor(white: 0.42, alpha: 1) : UIColor(white: 0.78, alpha: 1)
        backgroundColor = isHighlighted ? pressed : (isActive ? .white : (isSpecial ? special : regular))
    }
}
