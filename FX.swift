import SpriteKit
import UIKit

/// Эффекты и мелкие объекты. Все текстуры рисуются кодом — доп. картинки не нужны.
enum FX {

    // MARK: Текстуры

    private static func render(_ w: CGFloat, _ h: CGFloat, _ draw: (CGContext) -> Void) -> SKTexture {
        let img = UIGraphicsImageRenderer(size: CGSize(width: w, height: h)).image { draw($0.cgContext) }
        let t = SKTexture(image: img)
        t.filteringMode = .linear
        return t
    }

    private static func radial(_ c: CGContext, center: CGPoint, radius: CGFloat, inner: UIColor, outer: UIColor) {
        let colors = [inner.cgColor, outer.cgColor] as CFArray
        guard let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) else { return }
        c.drawRadialGradient(g, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
    }

    /// Мягкая точка (искры, пыль)
    static let dot: SKTexture = render(32, 32) { c in
        radial(c, center: CGPoint(x: 16, y: 16), radius: 16, inner: .white, outer: UIColor.white.withAlphaComponent(0))
    }

    /// Четырёхлучевая звёздочка
    static let star: SKTexture = render(32, 32) { c in
        let p = UIBezierPath()
        for k in 0..<8 {
            let a = CGFloat(k) * .pi / 4
            let r: CGFloat = k % 2 == 0 ? 16 : 3
            let pt = CGPoint(x: 16 + cos(a) * r, y: 16 + sin(a) * r)
            if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.close()
        c.setFillColor(UIColor.white.cgColor)
        c.addPath(p.cgPath)
        c.fillPath()
    }

    /// Свечение вокруг Люма
    static let glow: SKTexture = render(96, 96) { c in
        radial(c, center: CGPoint(x: 48, y: 48), radius: 48,
               inner: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 0.9),
               outer: UIColor(red: 1, green: 0.6, blue: 0.1, alpha: 0))
    }

    /// Люм: золотой шар с бликом
    static let lum: SKTexture = render(40, 40) { c in
        radial(c, center: CGPoint(x: 20, y: 20), radius: 20,
               inner: UIColor(red: 1, green: 0.9, blue: 0.4, alpha: 0.55),
               outer: UIColor(red: 1, green: 0.7, blue: 0.1, alpha: 0))
        let r = CGRect(x: 9, y: 9, width: 22, height: 22)
        c.saveGState()
        c.addEllipse(in: r)
        c.clip()
        radial(c, center: CGPoint(x: 17, y: 16), radius: 16,
               inner: UIColor(red: 1, green: 1, blue: 0.75, alpha: 1),
               outer: UIColor(red: 1, green: 0.62, blue: 0.05, alpha: 1))
        c.restoreGState()
        c.setStrokeColor(UIColor(red: 0.85, green: 0.45, blue: 0, alpha: 1).cgColor)
        c.setLineWidth(1.5)
        c.strokeEllipse(in: r)
        c.setFillColor(UIColor.white.withAlphaComponent(0.85).cgColor)
        c.fillEllipse(in: CGRect(x: 13, y: 12, width: 6, height: 4))
    }

    /// Щепка / обломок
    static let chip: SKTexture = render(14, 8) { c in
        c.setFillColor(UIColor(red: 0.6, green: 0.4, blue: 0.2, alpha: 1).cgColor)
        c.fill(CGRect(x: 0, y: 0, width: 14, height: 8))
    }

    /// Пучок травы
    static let tuft: SKTexture = render(30, 26) { c in
        let cols = [UIColor(red: 0.2, green: 0.55, blue: 0.15, alpha: 1), UIColor(red: 0.32, green: 0.72, blue: 0.2, alpha: 1)]
        let xs: [CGFloat] = [4, 12, 21]
        for (i, x) in xs.enumerated() {
            let p = UIBezierPath()
            p.move(to: CGPoint(x: x, y: 26))
            p.addQuadCurve(to: CGPoint(x: x + CGFloat(i - 1) * 6, y: 2), controlPoint: CGPoint(x: x + 1, y: 14))
            p.addLine(to: CGPoint(x: x + 5, y: 26))
            p.close()
            c.setFillColor(cols[i % 2].cgColor)
            c.addPath(p.cgPath)
            c.fillPath()
        }
    }

    /// Иконка Малютки для счётчика
    static let teensyIcon: SKTexture = render(40, 40) { c in
        c.setFillColor(UIColor(red: 0.3, green: 0.85, blue: 0.85, alpha: 1).cgColor)
        c.fillEllipse(in: CGRect(x: 3, y: 3, width: 34, height: 34))
        c.setStrokeColor(UIColor(red: 0.1, green: 0.5, blue: 0.55, alpha: 1).cgColor)
        c.setLineWidth(2)
        c.strokeEllipse(in: CGRect(x: 3, y: 3, width: 34, height: 34))
        c.setFillColor(UIColor.white.cgColor)
        c.fillEllipse(in: CGRect(x: 10, y: 12, width: 8, height: 10))
        c.fillEllipse(in: CGRect(x: 22, y: 12, width: 8, height: 10))
        c.setFillColor(UIColor.black.cgColor)
        c.fillEllipse(in: CGRect(x: 13, y: 15, width: 3, height: 4))
        c.fillEllipse(in: CGRect(x: 25, y: 15, width: 3, height: 4))
    }

    /// Вертикальный градиент (верх → низ)
    static func gradient(_ top: UIColor, _ bottom: UIColor) -> SKTexture {
        render(4, 256) { c in
            let colors = [top.cgColor, bottom.cgColor] as CFArray
            guard let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) else { return }
            c.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 256), options: [])
        }
    }

    // MARK: Партиклы

    /// Одноразовый взрыв частиц.
    static func burst(_ parent: SKNode, at p: CGPoint, tex: SKTexture? = nil, color: UIColor, count: Int,
                      speed: CGFloat, life: CGFloat, scale: CGFloat, gravity: CGFloat = 0,
                      add: Bool = true, z: CGFloat = 40) {
        let e = SKEmitterNode()
        e.particleTexture = tex ?? dot
        e.particleBirthRate = 5000
        e.numParticlesToEmit = count
        e.particleLifetime = life
        e.particleLifetimeRange = life * 0.5
        e.emissionAngleRange = .pi * 2
        e.particleSpeed = speed
        e.particleSpeedRange = speed * 0.6
        e.yAcceleration = gravity
        e.particleScale = scale
        e.particleScaleRange = scale * 0.5
        e.particleScaleSpeed = -scale / life * 0.7
        e.particleAlpha = 1
        e.particleAlphaSpeed = -1 / life
        e.particleColor = color
        e.particleColorBlendFactor = 1
        e.particleBlendMode = add ? .add : .alpha
        e.position = p
        e.zPosition = z
        parent.addChild(e)
        e.run(.sequence([.wait(forDuration: Double(life) * 1.6 + 0.1), .removeFromParent()]))
    }

    /// Расходящееся кольцо
    static func ring(_ parent: SKNode, at p: CGPoint, color: UIColor, radius: CGFloat = 40, z: CGFloat = 39) {
        let n = SKShapeNode(circleOfRadius: 8)
        n.strokeColor = color
        n.lineWidth = 3
        n.fillColor = .clear
        n.blendMode = .add
        n.position = p
        n.zPosition = z
        parent.addChild(n)
        n.run(.sequence([.group([.scale(to: radius / 8, duration: 0.35), .fadeOut(withDuration: 0.35)]),
                         .removeFromParent()]))
    }

    /// Облачко пыли у ног
    static func puff(_ parent: SKNode, at p: CGPoint, count: Int = 8) {
        burst(parent, at: p, color: UIColor(red: 0.95, green: 0.9, blue: 0.75, alpha: 1), count: count,
              speed: 45, life: 0.45, scale: 0.5, gravity: 25, add: false, z: 12)
    }

    // MARK: Текст

    static func label(_ s: String, _ size: CGFloat, _ color: UIColor = .white) -> SKLabelNode {
        let l = SKLabelNode(text: s)
        l.fontName = "AvenirNext-Heavy"
        l.fontSize = size
        l.fontColor = color
        l.verticalAlignmentMode = .center
        l.horizontalAlignmentMode = .center
        return l
    }

    /// Текст с обводкой (как заголовки в Rayman Legends)
    static func outlined(_ s: String, _ size: CGFloat, fill: UIColor, edge: UIColor) -> SKNode {
        let n = SKNode()
        let offs = [CGPoint(x: -1.5, y: -1.5), CGPoint(x: 1.5, y: -1.5), CGPoint(x: -1.5, y: 1.5), CGPoint(x: 1.5, y: 1.5)]
        for o in offs {
            let l = label(s, size, edge)
            l.position = o
            n.addChild(l)
        }
        n.addChild(label(s, size, fill))
        return n
    }

    /// Серая плашка-подсказка («Нажмите ✕ для прыжка»)
    static func prompt(_ text: String) -> SKNode {
        let l = label(text, 15, .white)
        let w = max(120, l.frame.width + 36)
        let bg = SKShapeNode(rectOf: CGSize(width: w, height: 34), cornerRadius: 10)
        bg.fillColor = UIColor(red: 0.22, green: 0.3, blue: 0.27, alpha: 0.85)
        bg.strokeColor = UIColor.white.withAlphaComponent(0.25)
        let n = SKNode()
        n.addChild(bg)
        n.addChild(l)
        n.zPosition = 60
        return n
    }

    // MARK: Малютка

    static func teensy() -> SKNode {
        let n = SKNode()
        func ell(_ w: CGFloat, _ h: CGFloat, _ x: CGFloat, _ y: CGFloat, _ c: UIColor) -> SKShapeNode {
            let s = SKShapeNode(ellipseOf: CGSize(width: w, height: h))
            s.fillColor = c
            s.strokeColor = UIColor(white: 0, alpha: 0.35)
            s.lineWidth = 1
            s.position = CGPoint(x: x, y: y)
            return s
        }
        let skin = UIColor(red: 0.97, green: 0.89, blue: 0.68, alpha: 1)
        n.addChild(ell(16, 20, 0, 0, UIColor(red: 0.95, green: 0.95, blue: 0.9, alpha: 1)))   // мантия
        n.addChild(ell(7, 8, -9, 2, skin))                                                       // руки
        n.addChild(ell(7, 8, 9, 2, skin))
        n.addChild(ell(20, 17, 0, 15, skin))                                                     // голова
        let hat = UIBezierPath()
        hat.move(to: CGPoint(x: -10, y: 20))
        hat.addLine(to: CGPoint(x: 2, y: 36))
        hat.addLine(to: CGPoint(x: 10, y: 20))
        hat.close()
        let h = SKShapeNode(path: hat.cgPath)
        h.fillColor = UIColor(red: 0.5, green: 0.3, blue: 0.7, alpha: 1)
        h.strokeColor = UIColor(white: 0, alpha: 0.35)
        n.addChild(h)
        for x: CGFloat in [-4, 4] {
            n.addChild(ell(6, 7, x, 16, .white))
            let p = ell(2.5, 3, x + 0.5, 16, .black)
            p.lineWidth = 0
            n.addChild(p)
        }
        return n
    }
}

// MARK: - Люм

/// Живой Люм: покачивается, пульсирует, притягивается к Рэйману вблизи.
final class LumNode: SKNode {
    private let inner = SKNode()
    var magnet = false
    var collected = false
    var speed: CGFloat = 160

    init(at p: CGPoint) {
        super.init()
        position = p
        zPosition = 11
        let glow = SKSpriteNode(texture: FX.glow)
        glow.size = CGSize(width: 44, height: 44)
        glow.blendMode = .add
        let core = SKSpriteNode(texture: FX.lum)
        core.size = CGSize(width: 26, height: 26)
        inner.addChild(glow)
        inner.addChild(core)
        addChild(inner)

        let bob = SKAction.moveBy(x: 0, y: 4, duration: Double.random(in: 0.7...1.1))
        bob.timingMode = .easeInEaseOut
        inner.run(.repeatForever(.sequence([bob, bob.reversed()])))
        glow.run(.repeatForever(.sequence([.scale(to: 1.3, duration: 0.5), .scale(to: 0.9, duration: 0.5)])))
        core.run(.repeatForever(.sequence([.scaleX(to: 0.8, duration: 0.6), .scaleX(to: 1.0, duration: 0.6)])))
    }
    required init?(coder: NSCoder) { fatalError() }

    func startMagnet() {
        magnet = true
        inner.removeAllActions()
        inner.position = .zero
        inner.run(.scale(to: 1.3, duration: 0.12))
    }
}
