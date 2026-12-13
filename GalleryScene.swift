import SpriteKit
import UIKit

// MARK: - Картина (рамка с уровнем / миром / порталом)

final class PaintingNode: SKNode {
    enum Art { case forest, world, tent, locked }

    let key: String
    let dest: RLDest?
    let locked: Bool
    let pw: CGFloat, ph: CGFloat
    private let standH: CGFloat = 40
    private var lastShake: TimeInterval = 0
    var halfW: CGFloat { pw / 2 + 14 }
    var centerY: CGFloat { standH + ph / 2 }      // центр картины от пола

    /// count = (спасено, всего) — рисуется на «короне» над рамкой.
    init(key: String, title: String?, art: Art, size: CGSize, dest: RLDest?, locked: Bool, count: (Int, Int)?) {
        self.key = key; self.dest = dest; self.locked = locked
        pw = size.width; ph = size.height
        super.init()

        let wood = UIColor(red: 0.5, green: 0.32, blue: 0.16, alpha: 1)
        let woodDark = UIColor(red: 0.3, green: 0.18, blue: 0.08, alpha: 1)

        // свечение вокруг открытой картины
        if !locked {
            let g = SKSpriteNode(texture: FX.glow)
            g.size = CGSize(width: pw * 1.9, height: ph * 1.6)
            g.position = CGPoint(x: 0, y: centerY)
            g.alpha = 0.3; g.blendMode = .add; g.zPosition = -1
            g.run(.repeatForever(.sequence([.fadeAlpha(to: 0.15, duration: 1.2), .fadeAlpha(to: 0.35, duration: 1.2)])))
            addChild(g)
        }

        // стойка и боковые балки
        for sx: CGFloat in [-1, 1] {
            let post = SKShapeNode(rectOf: CGSize(width: 10, height: ph + 60 + standH), cornerRadius: 3)
            post.fillColor = wood; post.strokeColor = woodDark; post.lineWidth = 1.5
            post.position = CGPoint(x: sx * (pw / 2 + 8), y: (ph + 60 + standH) / 2 - 6)
            post.zPosition = 0
            addChild(post)
        }
        let plank = SKShapeNode(rectOf: CGSize(width: pw + 40, height: 14), cornerRadius: 4)
        plank.fillColor = wood; plank.strokeColor = woodDark; plank.lineWidth = 1.5
        plank.position = CGPoint(x: 0, y: standH - 4); plank.zPosition = 2
        addChild(plank)
        let skull = SKShapeNode(circleOfRadius: 7)
        skull.fillColor = UIColor(white: 0.95, alpha: 1); skull.strokeColor = woodDark
        skull.position = CGPoint(x: 0, y: standH - 4); skull.zPosition = 3
        addChild(skull)
        for ex: CGFloat in [-2.5, 2.5] {
            let e = SKShapeNode(circleOfRadius: 1.6)
            e.fillColor = .black; e.strokeColor = .clear; e.position = CGPoint(x: ex, y: 1)
            skull.addChild(e)
        }

        // картина
        let crop = SKCropNode()
        crop.maskNode = SKSpriteNode(color: .white, size: size)
        crop.position = CGPoint(x: 0, y: centerY)
        crop.zPosition = 1
        let (top, bot) = PaintingNode.colors(art)
        crop.addChild(SKSpriteNode(texture: FX.gradient(top, bot), size: size))
        switch art {
        case .forest:
            for name in ["l1_sky", "l1_far"] {
                if let t = Atlas.full(name) {
                    let ts = t.size(), kk = max(size.width / ts.width, size.height / ts.height)
                    let s = SKSpriteNode(texture: t)
                    s.size = CGSize(width: ts.width * kk, height: ts.height * kk)
                    crop.addChild(s)
                }
            }
        case .world:
            let t = FX.teensy(); t.setScale(min(size.width, size.height) / 40); t.position = CGPoint(x: 0, y: -size.height * 0.2)
            crop.addChild(t)
        case .tent:
            let l = FX.outlined("⌂", min(size.width, size.height) * 0.6, fill: .white, edge: wood)
            crop.addChild(l)
        case .locked:
            crop.addChild(FX.label("🔒", min(size.width, size.height) * 0.45))
        }
        addChild(crop)

        let frame = SKShapeNode(rectOf: CGSize(width: size.width + 8, height: size.height + 8), cornerRadius: 4)
        frame.strokeColor = wood; frame.lineWidth = 9; frame.fillColor = .clear
        frame.position = CGPoint(x: 0, y: centerY); frame.zPosition = 3
        addChild(frame)

        // «корона» со счётчиком Малюток
        if let c = count {
            let w = pw + 34
            let crown = SKShapeNode(rectOf: CGSize(width: w, height: 30), cornerRadius: 14)
            crown.fillColor = UIColor(red: 0.96, green: 0.68, blue: 0.12, alpha: 1)
            crown.strokeColor = UIColor(red: 0.6, green: 0.35, blue: 0.05, alpha: 1); crown.lineWidth = 2
            crown.position = CGPoint(x: 0, y: standH + ph + 26); crown.zPosition = 4
            addChild(crown)
            if c.1 <= 8 {
                let step: CGFloat = 16
                for i in 0..<c.1 {
                    let d = SKShapeNode(circleOfRadius: 5.5)
                    d.fillColor = i < c.0 ? UIColor(red: 0.3, green: 0.9, blue: 0.9, alpha: 1) : UIColor(red: 0.35, green: 0.25, blue: 0.1, alpha: 1)
                    d.strokeColor = UIColor(red: 0.6, green: 0.35, blue: 0.05, alpha: 1)
                    d.position = CGPoint(x: (CGFloat(i) - CGFloat(c.1 - 1) / 2) * step, y: 0)
                    crown.addChild(d)
                }
            } else {
                crown.addChild(FX.label("\(c.0)/\(c.1)", 13, UIColor(red: 0.3, green: 0.15, blue: 0, alpha: 1)))
            }
        }

        if let t = title {
            let l = FX.outlined(t, 16, fill: .white, edge: UIColor(red: 0.9, green: 0.45, blue: 0.1, alpha: 1))
            l.position = CGPoint(x: 0, y: -20)
            l.zPosition = 5
            addChild(l)
        }
    }
    private static func colors(_ a: Art) -> (UIColor, UIColor) {
        switch a {
        case .forest: return (UIColor(red: 0.55, green: 0.85, blue: 0.5, alpha: 1), UIColor(red: 0.12, green: 0.4, blue: 0.2, alpha: 1))
        case .world: return (UIColor(red: 0.3, green: 0.8, blue: 0.5, alpha: 1), UIColor(red: 0.1, green: 0.4, blue: 0.6, alpha: 1))
        case .tent: return (UIColor(red: 1, green: 0.93, blue: 0.7, alpha: 1), UIColor(red: 0.85, green: 0.6, blue: 0.35, alpha: 1))
        case .locked: return (UIColor(white: 0.35, alpha: 1), UIColor(white: 0.15, alpha: 1))
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    /// Если картина закрыта — вздрагивает.
    func shake(_ now: TimeInterval) {
        guard now - lastShake > 0.8 else { return }
        lastShake = now
        run(.sequence([.moveBy(x: -5, y: 0, duration: 0.05), .moveBy(x: 10, y: 0, duration: 0.07),
                       .moveBy(x: -10, y: 0, duration: 0.07), .moveBy(x: 5, y: 0, duration: 0.05)]))
    }
}

// MARK: - Хаб: Главная галерея и галерея мира

final class GalleryScene: SKScene {
    private let worldId: Int?
    private let world = SKNode(), cam = SKCameraNode(), pad = Pad(), player = RayPlayer()
    private var paintings: [PaintingNode] = []
    private var floorY: CGFloat = 0, worldW: CGFloat = 0
    private var hint: SKNode?, hintText = ""
    private let counter = FX.label("", 20, UIColor(red: 0.6, green: 1, blue: 1, alpha: 1))
    private var busy = false
    private var lastT: TimeInterval = 0

    init(size: CGSize, world: Int?) {
        worldId = world
        super.init(size: size)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func didMove(to view: SKView) {
        view.isMultipleTouchEnabled = true
        view.preferredFramesPerSecond = 60
        let W = size.width, H = size.height
        floorY = H * 0.27
        addChild(world); addChild(cam)
        camera = cam
        world.zPosition = 1

        // фон: шатёр (главная) или синее небо (галерея мира)
        let isMain = worldId == nil
        let bg = SKSpriteNode(texture: isMain
            ? FX.gradient(UIColor(red: 1, green: 0.95, blue: 0.75, alpha: 1), UIColor(red: 0.88, green: 0.68, blue: 0.42, alpha: 1))
            : FX.gradient(UIColor(red: 0.3, green: 0.62, blue: 0.92, alpha: 1), UIColor(red: 0.14, green: 0.3, blue: 0.5, alpha: 1)),
            size: CGSize(width: W + 8, height: H + 8))
        bg.zPosition = -100
        cam.addChild(bg)

        // картины
        let slots: [(String, Int)]
        if let wid = worldId, let w = RLData.world(wid) {
            slots = [("back", 0)] + w.levels.map { ("l\($0.id)", $0.id) }
        } else {
            slots = [("w0", 0), ("lockW", 1)]
        }
        let startX: CGFloat = isMain ? W * 0.5 : 150
        let gap: CGFloat = isMain ? 300 : 250
        worldW = max(W * 1.25, startX + gap * CGFloat(slots.count) + 120)

        buildFloor()
        for (i, s) in slots.enumerated() {
            let p = makePainting(s.0, s.1)
            let px: CGFloat = isMain ? startX + CGFloat(i) * gap : (i == 0 ? 150 : 300 + CGFloat(i - 1) * gap)
            p.position = CGPoint(x: px, y: floorY)
            p.zPosition = 5
            world.addChild(p)
            paintings.append(p)
        }

        // игрок
        player.position = CGPoint(x: 90, y: floorY + player.footOffset)
        if let key = RLNav.spawn, let p = paintings.first(where: { $0.key == key }) {
            player.position.x = p.position.x + p.halfW + 40
        }
        RLNav.spawn = nil
        player.zPosition = 10
        player.setWorld(world)
        world.addChild(player)
        arrive()

        // HUD
        let title = FX.outlined(isMain ? "Главная галерея" : (RLData.world(worldId ?? 0)?.title ?? ""), 24,
                                fill: UIColor(red: 1, green: 0.9, blue: 0.3, alpha: 1), edge: UIColor(red: 0.5, green: 0.3, blue: 0, alpha: 1))
        title.position = CGPoint(x: -W / 2 + 20 + title.calculateAccumulatedFrame().width / 2, y: H / 2 - 32)
        title.zPosition = 800
        cam.addChild(title)
        let icon = SKSpriteNode(texture: FX.teensyIcon, size: CGSize(width: 30, height: 30))
        icon.position = CGPoint(x: W / 2 - 130, y: H / 2 - 32); icon.zPosition = 800
        cam.addChild(icon)
        counter.horizontalAlignmentMode = .left
        counter.position = CGPoint(x: W / 2 - 108, y: H / 2 - 32); counter.zPosition = 800
        cam.addChild(counter)
        refreshCounter()

        pad.layout(size)
        cam.addChild(pad)
        cam.position = CGPoint(x: min(max(player.position.x, W / 2), worldW - W / 2), y: H / 2)
    }

    private func refreshCounter() { counter.text = "\(RLSave.rescued.count)/\(RLSave.totalTeensies)" }

    // MARK: Постройка

    private func buildFloor() {
        let H = size.height
        let ground = SKSpriteNode(color: UIColor(red: 0.72, green: 0.56, blue: 0.4, alpha: 1),
                                 size: CGSize(width: worldW + 800, height: floorY))
        ground.anchorPoint = .zero; ground.position = CGPoint(x: -400, y: 0); ground.zPosition = 1
        world.addChild(ground)
        let edge = SKSpriteNode(color: UIColor(red: 0.55, green: 0.4, blue: 0.26, alpha: 1),
                                size: CGSize(width: worldW + 800, height: 6))
        edge.anchorPoint = .zero; edge.position = CGPoint(x: -400, y: floorY - 6); edge.zPosition = 2
        world.addChild(edge)
        var x: CGFloat = -400
        while x < worldW + 400 {                                  // швы плит
            let l = SKSpriteNode(color: UIColor(red: 0.5, green: 0.36, blue: 0.24, alpha: 0.6), size: CGSize(width: 2, height: floorY - 6))
            l.anchorPoint = .zero; l.position = CGPoint(x: x, y: 0); l.zPosition = 2
            world.addChild(l)
            x += 90
        }
        // шторы шатра по краям
        for side: CGFloat in [0, 1] {
            let p = UIBezierPath()
            let x0: CGFloat = side == 0 ? 0 : worldW
            let dir: CGFloat = side == 0 ? 1 : -1
            p.move(to: CGPoint(x: x0, y: H))
            p.addLine(to: CGPoint(x: x0 + dir * 170, y: H))
            p.addQuadCurve(to: CGPoint(x: x0 + dir * 40, y: floorY), controlPoint: CGPoint(x: x0 + dir * 150, y: H * 0.45))
            p.addLine(to: CGPoint(x: x0, y: floorY))
            p.close()
            let s = SKShapeNode(path: p.cgPath)
            s.fillColor = worldId == nil ? UIColor(red: 0.8, green: 0.5, blue: 0.25, alpha: 1) : UIColor(red: 0.2, green: 0.35, blue: 0.3, alpha: 1)
            s.strokeColor = .clear; s.zPosition = 3
            world.addChild(s)
        }
        // бочки справа
        for (i, dx) in [CGFloat(-130), -80, -105].enumerated() {
            let b = SKShapeNode(rectOf: CGSize(width: 38, height: 46), cornerRadius: 9)
            b.fillColor = UIColor(red: 0.55, green: 0.36, blue: 0.18, alpha: 1)
            b.strokeColor = UIColor(red: 0.3, green: 0.18, blue: 0.08, alpha: 1); b.lineWidth = 2
            b.position = CGPoint(x: worldW + dx, y: floorY + 21 + (i == 2 ? 44 : 0)); b.zPosition = 4
            world.addChild(b)
        }
    }

    private func makePainting(_ key: String, _ n: Int) -> PaintingNode {
        switch key {
        case "w0":
            let w = RLData.worlds[0]
            let total = w.levels.reduce(0) { $0 + $1.teensies }
            let got = w.levels.reduce(0) { $0 + RLSave.rescued(inLevel: $1.id) }
            return PaintingNode(key: key, title: w.title, art: .world, size: CGSize(width: 124, height: 154),
                                dest: .world(w.id), locked: false, count: (got, total))
        case "back":
            return PaintingNode(key: key, title: "Главная галерея", art: .tent, size: CGSize(width: 84, height: 108),
                                dest: .main, locked: false, count: nil)
        case "lockW":
            return PaintingNode(key: key, title: "Скоро", art: .locked, size: CGSize(width: 124, height: 154),
                                dest: nil, locked: true, count: nil)
        default:
            let l = RLData.level(n)!
            return PaintingNode(key: key, title: l.locked ? "???" : l.title, art: l.locked ? .locked : .forest,
                                size: CGSize(width: 124, height: 154), dest: l.locked ? nil : .level(l.id), locked: l.locked,
                                count: l.locked ? nil : (RLSave.rescued(inLevel: l.id), l.teensies))
        }
    }

    // MARK: Появление / вход в картину

    private func arrive() {
        player.locked = true
        player.setScale(0.2)
        player.alpha = 0
        FX.burst(world, at: CGPoint(x: player.position.x, y: player.position.y), color: .white, count: 30, speed: 120, life: 0.6, scale: 0.5)
        player.run(.sequence([.group([.scale(to: 1, duration: 0.35), .fadeIn(withDuration: 0.3)]),
                              .run { [weak self] in self?.player.locked = false }]))
    }

    private func enter(_ p: PaintingNode) {
        guard !busy, let dest = p.dest else { return }
        busy = true
        pad.enabled = false
        player.locked = true
        player.vel = .zero
        // после входа Рэйман появится рядом с «обратной» картиной
        switch dest {
        case .world: RLNav.spawn = "back"
        case .main: RLNav.spawn = "w0"
        case .level: RLNav.spawn = nil
        }
        let target = CGPoint(x: p.position.x, y: p.position.y + p.centerY)
        FX.ring(world, at: target, color: .white, radius: 90)
        FX.burst(world, at: target, color: .white, count: 40, speed: 160, life: 0.7, scale: 0.5)
        player.run(.group([.move(to: target, duration: 0.5), .scale(to: 0.15, duration: 0.5), .fadeAlpha(to: 0, duration: 0.5)]))
        cam.run(.group([.move(to: target, duration: 0.5), .scale(to: 0.6, duration: 0.5)]))
        let flash = SKSpriteNode(color: .white, size: CGSize(width: size.width * 2, height: size.height * 2))
        flash.alpha = 0; flash.zPosition = 2000
        cam.addChild(flash)
        flash.run(.sequence([.wait(forDuration: 0.25), .fadeIn(withDuration: 0.3)]))
        run(.sequence([.wait(forDuration: 0.6), .run { [weak self] in
            guard let s = self else { return }
            RLNav.go(dest, from: s)
        }]))
    }

    // MARK: Цикл

    override func update(_ t: TimeInterval) {
        let dt = CGFloat(lastT == 0 ? 1.0 / 60.0 : min(1.0 / 30.0, t - lastT))
        lastT = t
        let inp = pad.take()
        player.update(dt, inp, floorY: floorY, platforms: [], minX: 60, maxX: worldW - 60)
        if busy { return }

        let W = size.width
        let tx = min(max(player.position.x + player.facing * 40, W / 2), worldW - W / 2)
        cam.position.x += (tx - cam.position.x) * min(1, 6 * dt)
        cam.position.y = size.height / 2

        let near = paintings.first { abs($0.position.x - player.position.x) < $0.halfW }
        var text = ""
        if let n = near { text = n.locked ? "Пока недоступно" : "Подпрыгните, чтобы войти" }
        setHint(text)
        if let n = near, !player.onGround, player.position.y - floorY > 55 {
            if n.locked { n.shake(t) } else { enter(n) }
        }
    }

    private func setHint(_ text: String) {
        guard text != hintText else { return }
        hintText = text
        hint?.removeFromParent()
        hint = nil
        guard !text.isEmpty else { return }
        let h = FX.prompt(text)
        h.position = CGPoint(x: 0, y: -size.height / 2 + 28)
        h.alpha = 0
        h.run(.fadeIn(withDuration: 0.15))
        cam.addChild(h)
        hint = h
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { pad.began(touches, in: cam) }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { pad.moved(touches, in: cam) }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { pad.ended(touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { pad.ended(touches) }
}
