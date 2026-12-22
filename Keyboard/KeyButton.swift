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
            sendActions(for: .touchCancel) // No finger to lift: close the pop-up.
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

/// Pop-up with the pressed character above its key. One reusable view covers the whole keyboard,
/// ignores touches and takes no part in the layout of the keys.
final class KeyCalloutView: UIView {
    private let label = UILabel()
    private(set) weak var key: KeyButton?
    /// A long press cancels the touch of the key, but the pop-up stays with the alternate character.
    private(set) var isHeld = false

    override class var layerClass: AnyClass { CAShapeLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        isHidden = true
        layer.zPosition = 1 // Above the suggestion bar, which is added later.
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOffset = CGSize(width: 0, height: 1)
        layer.shadowOpacity = 0.3
        layer.shadowRadius = 4
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.5
        label.baselineAdjustment = .alignCenters
        addSubview(label)
    }

    required init?(coder: NSCoder) {
        fatalError("Use init(frame:)")
    }

    func show(_ text: String, over key: KeyButton, held: Bool = false) {
        self.key = key
        isHeld = held
        // Opaque, unlike the keys: it covers other characters.
        let fill = key.isDark ? UIColor(white: 0.42, alpha: 1) : UIColor.white
        (layer as? CAShapeLayer)?.fillColor = fill.cgColor
        label.textColor = key.isDark ? UIColor.white : UIColor.black
        label.text = text
        follow()
        layer.removeAllAnimations()
        alpha = 1
        isHidden = false
    }

    /// Keeps the pop-up on its key, for example when the suggestion bar appears and moves the rows.
    func follow() {
        guard let key else { return }
        let callout = KeyCalloutGeometry(key: key.convert(key.bounds, to: self),
                                         keyFontSize: key.titleLabel?.font.pointSize ?? 24,
                                         keyboardWidth: bounds.width)
        let outline = Self.outline(of: callout)
        (layer as? CAShapeLayer)?.path = outline
        layer.shadowPath = outline
        label.font = UIFont.systemFont(ofSize: callout.fontSize, weight: .regular)
        label.frame = callout.text
    }

    /// A quick tap is too short to notice the pop-up, so it fades out instead of vanishing at once.
    func hide(animated: Bool = true) {
        key = nil
        isHeld = false
        guard animated, !isHidden else {
            layer.removeAllAnimations()
            isHidden = true
            return
        }
        UIView.animate(withDuration: 0.12, delay: 0, options: [.beginFromCurrentState], animations: {
            self.alpha = 0
        }, completion: { finished in
            if finished, self.key == nil { self.isHidden = true }
        })
    }

    private static func outline(of callout: KeyCalloutGeometry) -> CGPath {
        let head = callout.head, r = KeyCalloutGeometry.headRadius, s = KeyCalloutGeometry.stemRadius
        guard let stem = callout.stem else { return UIBezierPath(roundedRect: head, cornerRadius: r).cgPath }
        let shoulder = (head.maxY - r + stem.minY) / 2
        let path = UIBezierPath()
        path.move(to: CGPoint(x: head.minX + r, y: head.minY))
        path.addLine(to: CGPoint(x: head.maxX - r, y: head.minY))
        path.addQuadCurve(to: CGPoint(x: head.maxX, y: head.minY + r), controlPoint: CGPoint(x: head.maxX, y: head.minY))
        path.addLine(to: CGPoint(x: head.maxX, y: head.maxY - r))
        path.addCurve(to: CGPoint(x: stem.maxX, y: stem.minY),
                      controlPoint1: CGPoint(x: head.maxX, y: shoulder), controlPoint2: CGPoint(x: stem.maxX, y: shoulder))
        path.addLine(to: CGPoint(x: stem.maxX, y: stem.maxY - s))
        path.addQuadCurve(to: CGPoint(x: stem.maxX - s, y: stem.maxY), controlPoint: CGPoint(x: stem.maxX, y: stem.maxY))
        path.addLine(to: CGPoint(x: stem.minX + s, y: stem.maxY))
        path.addQuadCurve(to: CGPoint(x: stem.minX, y: stem.maxY - s), controlPoint: CGPoint(x: stem.minX, y: stem.maxY))
        path.addLine(to: CGPoint(x: stem.minX, y: stem.minY))
        path.addCurve(to: CGPoint(x: head.minX, y: head.maxY - r),
                      controlPoint1: CGPoint(x: stem.minX, y: shoulder), controlPoint2: CGPoint(x: head.minX, y: shoulder))
        path.addLine(to: CGPoint(x: head.minX, y: head.minY + r))
        path.addQuadCurve(to: CGPoint(x: head.minX + r, y: head.minY), controlPoint: CGPoint(x: head.minX, y: head.minY))
        path.close()
        return path.cgPath
    }
}
