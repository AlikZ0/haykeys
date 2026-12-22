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
    /// Extra touch area around the visible key. It must cover only empty space.
    var touchOutsets = UIEdgeInsets.zero

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        if super.point(inside: point, with: event) { return true }
        let area = UIEdgeInsets(top: -touchOutsets.top, left: -touchOutsets.left,
                                bottom: -touchOutsets.bottom, right: -touchOutsets.right)
        return bounds.inset(by: area).contains(point)
    }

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
        // Letters have their own side bearings; the full width keeps wide ones such as պ unscaled.
        let side: CGFloat = special ? 1 : 0
        contentEdgeInsets = UIEdgeInsets(top: 1, left: side, bottom: 1, right: side)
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
    /// For the row with Shift and Delete at its ends: makes them wider than the keys between them.
    func widenEdgeKeys() {
        let keys = arrangedSubviews
        guard keys.count > 3 else { return }
        let ratio = CGFloat(KeyboardGeometry.edgeKeyRatio(for: keys.count - 2))
        distribution = .fill
        for (index, key) in keys.enumerated() where index != 1 {
            let isEdge = index == 0 || index == keys.count - 1
            key.widthAnchor.constraint(equalTo: keys[1].widthAnchor, multiplier: isEdge ? ratio : 1).isActive = true
        }
    }

    /// Moves Shift and Delete away from the letters. The nearer key gets each half of that gap;
    /// Shift and Delete also get the side margin and half of the gaps above and below.
    func spaceEdgeKeys(_ geometry: KeyboardGeometry, rowGap: CGFloat) {
        let keys = arrangedSubviews.compactMap { $0 as? KeyButton }
        guard keys.count > 3, let left = keys.first, let right = keys.last else { return }
        let gap = CGFloat(geometry.edgeKeyGap), side = CGFloat(geometry.sideInset)
        spacing = CGFloat(geometry.edgeRowGap)
        setCustomSpacing(gap, after: left)
        setCustomSpacing(gap, after: keys[keys.count - 2])
        let half = gap / 2 + 0.5
        left.touchOutsets = UIEdgeInsets(top: rowGap / 2, left: side, bottom: rowGap / 2, right: half)
        right.touchOutsets = UIEdgeInsets(top: rowGap / 2, left: half, bottom: rowGap / 2, right: side)
        keys[1].touchOutsets.left = half
        keys[keys.count - 2].touchOutsets.right = half
    }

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
    /// Shift or Delete when the point is in the empty space that belongs to them, up to the screen edge.
    private func extendedKey(at point: CGPoint, with event: UIEvent?) -> UIView? {
        for case let row as KeyRow in arrangedSubviews where !row.isHidden && row.isUserInteractionEnabled {
            for case let key as KeyButton in row.arrangedSubviews where key.touchOutsets != .zero {
                if let hit = key.hitTest(convert(point, to: key), with: event) { return hit }
            }
        }
        return nil
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        super.point(inside: point, with: event) || extendedKey(at: point, with: event) != nil
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        guard hit === self || hit is KeyRow else { return hit }
        if let key = extendedKey(at: point, with: event) { return key }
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
