import UIKit

final class BubbleDisc: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }
    private let glyph = UILabel()

    init(knob: Bool = false) {
        super.init(frame: .zero)
        let g = layer as! CAGradientLayer
        g.type = .radial
        g.startPoint = CGPoint(x: 0.4, y: 0.35)
        g.endPoint = CGPoint(x: 1, y: 1)
        if knob {
            g.colors = [UIColor(red: 1, green: 0.97, blue: 0.9, alpha: 1),
                        UIColor(red: 0.82, green: 0.76, blue: 0.64, alpha: 1)].map { $0.cgColor }
            layer.borderColor = UIColor(red: 0.2, green: 0.5, blue: 0.85, alpha: 1).cgColor
            layer.borderWidth = 3
            glyph.text = "🌀"; glyph.textAlignment = .center; glyph.alpha = 0.55
            addSubview(glyph)
        } else {
            g.colors = [UIColor(red: 0.55, green: 0.88, blue: 1, alpha: 0.95),
                        UIColor(red: 0.10, green: 0.55, blue: 0.95, alpha: 0.95),
                        UIColor(red: 0.04, green: 0.28, blue: 0.72, alpha: 0.95)].map { $0.cgColor }
            g.locations = [0, 0.6, 1]
            layer.borderColor = UIColor(red: 0.06, green: 0.32, blue: 0.75, alpha: 1).cgColor
            layer.borderWidth = 4
        }
        isUserInteractionEnabled = false
    }
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.width / 2
        glyph.frame = bounds
        glyph.font = .systemFont(ofSize: bounds.width * 0.5)
    }
}

final class BubbleButton: UIView {
    var onDown: (() -> Void)?
    var onUp: (() -> Void)?
    private let disc = BubbleDisc()
    private let glyph = UILabel(), badge = UILabel()

    init(glyph g: String, badge b: String) {
        super.init(frame: .zero)
        addSubview(disc)
        glyph.text = g; glyph.textAlignment = .center
        addSubview(glyph)
        badge.text = b; badge.textAlignment = .center; badge.textColor = .white
        badge.backgroundColor = UIColor(white: 0.1, alpha: 0.75)
        badge.layer.borderColor = UIColor.white.cgColor; badge.layer.borderWidth = 1.5
        badge.isHidden = b.isEmpty
        addSubview(badge)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        disc.frame = bounds
        glyph.frame = bounds
        glyph.font = .systemFont(ofSize: bounds.width * 0.46)
        let d = bounds.width * 0.34
        badge.frame = CGRect(x: bounds.width - d * 0.95, y: bounds.height - d * 0.95, width: d, height: d)
        badge.font = .systemFont(ofSize: d * 0.42, weight: .heavy)
        badge.layer.cornerRadius = d / 2
        badge.layer.masksToBounds = true
    }

    private func press(_ on: Bool) {
        UIView.animate(withDuration: 0.06) {
            self.transform = on ? CGAffineTransform(scaleX: 0.92, y: 0.92) : .identity
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { press(true); onDown?() }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { press(false); onUp?() }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { press(false); onUp?() }
}

final class JoystickView: UIView {
    var onChange: ((CGVector) -> Void)?
    private let base = BubbleDisc()
    private let knob = BubbleDisc(knob: true)
    private var baseCenter = CGPoint.zero
    private var radius: CGFloat = 60
    private var tracked: UITouch?

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(base); addSubview(knob)
    }
    required init?(coder: NSCoder) { fatalError() }

    func layoutStick(center: CGPoint, baseSize: CGFloat, knobSize: CGFloat) {
        baseCenter = center
        radius = baseSize / 2
        base.bounds = CGRect(x: 0, y: 0, width: baseSize, height: baseSize); base.center = center
        knob.bounds = CGRect(x: 0, y: 0, width: knobSize, height: knobSize); knob.center = center
    }

    private func update(_ t: UITouch) {
        let p = t.location(in: self)
        var dx = (p.x - baseCenter.x) / radius, dy = (p.y - baseCenter.y) / radius
        let len = hypot(dx, dy)
        if len > 1 { dx /= len; dy /= len }
        knob.center = CGPoint(x: baseCenter.x + dx * radius * 0.75, y: baseCenter.y + dy * radius * 0.75)
        onChange?(CGVector(dx: dx, dy: dy))
    }

    private func release() {
        tracked = nil
        UIView.animate(withDuration: 0.08) { self.knob.center = self.baseCenter }
        onChange?(.zero)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard tracked == nil, let t = touches.first else { return }
        tracked = t; update(t)
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let t = tracked, touches.contains(t) { update(t) }
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let t = tracked, touches.contains(t) { release() }
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let t = tracked, touches.contains(t) { release() }
    }
}

final class MenuButton: UIButton {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    init(title: String, gold: Bool = false) {
        super.init(frame: .zero)
        let g = layer as! CAGradientLayer
        let cols: [UIColor] = gold
            ? [UIColor(red: 1, green: 0.88, blue: 0.4, alpha: 1), UIColor(red: 0.95, green: 0.62, blue: 0.12, alpha: 1)]
            : [UIColor(red: 0.98, green: 0.56, blue: 0.26, alpha: 1), UIColor(red: 0.82, green: 0.33, blue: 0.12, alpha: 1)]
        g.colors = cols.map { $0.cgColor }
        layer.cornerRadius = 8
        layer.masksToBounds = true
        layer.borderWidth = 3
        layer.borderColor = UIColor(red: 0.45, green: 0.1, blue: 0.08, alpha: 1).cgColor
        setTitle(title, for: .normal)
        setTitleColor(gold ? UIColor(red: 0.3, green: 0.08, blue: 0.04, alpha: 1) : UIColor(red: 1, green: 0.93, blue: 0.8, alpha: 1), for: .normal)
        titleLabel?.font = UIFont(name: "AvenirNext-Heavy", size: 20) ?? .boldSystemFont(ofSize: 20)
    }
    required init?(coder: NSCoder) { fatalError() }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.75 : 1 }
    }
}
