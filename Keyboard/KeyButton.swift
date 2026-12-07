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

    override var isEnabled: Bool {
        didSet { if isEnabled != oldValue { updateColors() } }
    }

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
        titleLabel?.minimumScaleFactor = 0.72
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
        if case .insert(let value)? = keyAction, value != "ե" && value != "ւ", menu == nil {
            sendActions(for: .touchDown)
            return true
        }
        return super.accessibilityActivate()
    }

    func updateColors() {
        let foreground: UIColor = isActive ? .black : (isDark ? .white : .black)
        updateBackground()
        layer.shadowOpacity = 0
        setTitleColor(foreground, for: .normal)
        setTitleColor(foreground.withAlphaComponent(0.35), for: .disabled)
        tintColor = isEnabled ? foreground : foreground.withAlphaComponent(0.30)
    }

    private func updateBackground() {
        let regular = isDark ? UIColor(white: 1, alpha: 0.17) : UIColor(white: 1, alpha: 0.94)
        let special = regular
        let pressed = isDark ? UIColor(white: 1, alpha: 0.32) : UIColor(white: 0, alpha: 0.13)
        if !isEnabled {
            backgroundColor = isDark ? UIColor(white: 1, alpha: 0.34) : UIColor(white: 1, alpha: 0.55)
        } else {
            backgroundColor = isHighlighted ? pressed : (isActive ? .white : (isSpecial ? special : regular))
        }
    }
}

// Only fill the actual gaps between adjacent keys, never steal a direct hit.
final class KeyRow: UIStackView {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        guard hit === self else { return hit }
        let keys = arrangedSubviews.compactMap { $0 as? KeyButton }
            .filter { !$0.isHidden && $0.isUserInteractionEnabled && $0.isEnabled }
        guard let first = keys.first, let last = keys.last,
              point.x >= first.frame.minX, point.x <= last.frame.maxX else { return hit }
        // Different-width keys require edge distance, not center distance.
        let edge = keys.min { distance($0.frame, point) < distance($1.frame, point) }
        guard let key = edge, distance(key.frame, point) <= spacing / 2 + 0.5 else { return hit }
        guard case .insert(let value)? = key.keyAction, value != "ե", value != "ւ", key.menu == nil else { return hit }
        return key
    }

    private func distance(_ rect: CGRect, _ point: CGPoint) -> CGFloat {
        max(0, max(rect.minX - point.x, point.x - rect.maxX))
    }
}

/// Fill the narrow gaps between rows, preserving direct hits and special controls.
final class KeyGrid: UIStackView {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        guard hit === self || hit is KeyRow else { return hit }
        var nearest: KeyButton?
        var best = CGFloat.greatestFiniteMagnitude
        for case let row as KeyRow in arrangedSubviews where !row.isHidden {
            for case let key as KeyButton in row.arrangedSubviews where !key.isHidden && key.isEnabled && key.isUserInteractionEnabled {
                guard case .insert(let value)? = key.keyAction, value != "ե", value != "ւ", key.menu == nil else { continue }
                let rect = key.convert(key.bounds, to: self)
                let dx = max(0, max(rect.minX - point.x, point.x - rect.maxX))
                let dy = max(0, max(rect.minY - point.y, point.y - rect.maxY))
                guard dx <= row.spacing / 2 + 0.5, dy <= spacing / 2 + 0.5 else { continue }
                let distance = dx * dx + dy * dy
                if distance < best { best = distance; nearest = key }
            }
        }
        return nearest ?? hit
    }
}
