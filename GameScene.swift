import SpriteKit

enum GameAttack { case punch, kick, charged, uppercut }

struct GameInput {
    var moveX: CGFloat = 0
    var down = false, up = false
    var jumpHeld = false, runHeld = false, attackHeld = false
    var jumpPressed = false, attackPressed = false
}

private final class Enemy {
    let node: SKSpriteNode
    let minX: CGFloat, maxX: CGFloat
    var dir: CGFloat = 1
    var alive = true
    init(node: SKSpriteNode, minX: CGFloat, maxX: CGFloat) {
        self.node = node; self.minX = minX; self.maxX = maxX
    }
}

final class GameScene: SKScene {
    var input = GameInput()
    var onHUD: ((Int, Int, Int) -> Void)?
    var onHaptic: (() -> Void)?

    private enum Life { case alive, inflating, bubble }

    // World
    private let world = SKNode()
    private let rig = RaymanRig()
    private var layers: [(SKNode, CGFloat)] = []
    private var solids: [CGRect] = []
    private var oneWay: [CGRect] = []
    private var lums: [SKSpriteNode] = []
    private var enemies: [Enemy] = []
    private let levelW: CGFloat = 4500
    private let gTop: CGFloat = 84
    private let groundSegs: [ClosedRange<CGFloat>] = [-300...950, 1090...2050, 2200...3050, 3150...4800]

    // Player
    private var pos = CGPoint(x: 120, y: 120)
    private var vel = CGVector.zero
    private var facing: CGFloat = 1
    private var onGround = false
    private var isLow = false
    private var life: Life = .alive
    private var lifeTimer: CGFloat = 0
    private var lastSafe = CGPoint(x: 120, y: 120)

    private var coyote: CGFloat = 0
    private var jumpBuffer: CGFloat = 0
    private var lockTimer: CGFloat = 0
    private var landTimer: CGFloat = 0
    private var slideTimer: CGFloat = 0
    private var wallJumpTimer: CGFloat = 0
    private var wallRunTime: CGFloat = 1.0
    private var wallRunActive: CGFloat = 0
    private var wallSide: CGFloat = 0
    private var invuln: CGFloat = 0
    private var victoryTimer: CGFloat = 0
    private var chargeTime: CGFloat = 0
    private var glideTotal: CGFloat = 0
    private var attack: GameAttack?
    private var attackTimer: CGFloat = 0
    private var diving = false
    private var forceRestart = false

    private var score = 0, collected = 0, kills = 0
    private var lastT: TimeInterval = 0

    // MARK: Setup

    override func didMove(to view: SKView) {
        guard world.parent == nil else { return }
        backgroundColor = SKColor(red: 0.47, green: 0.78, blue: 0.93, alpha: 1)
        buildBackground()
        addChild(world)
        buildLevel()
        rig.zPosition = 10
        world.addChild(rig)
        respawn()
        notifyHUD()
    }

    private func hills(_ color: SKColor, base: CGFloat, amp: CGFloat, wave: CGFloat, width: CGFloat, z: CGFloat) -> SKShapeNode {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 0, y: -400))
        var x: CGFloat = 0
        while x <= width {
            p.addLine(to: CGPoint(x: x, y: base + sin(x / wave) * amp + sin(x / (wave * 0.37)) * amp * 0.3))
            x += 24
        }
        p.addLine(to: CGPoint(x: width, y: -400))
        p.closeSubpath()
        let n = SKShapeNode(path: p)
        n.fillColor = color; n.strokeColor = .clear; n.zPosition = z
        return n
    }

    private func buildBackground() {
        let h = size.height
        let specs: [(SKColor, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (SKColor(red: 0.55, green: 0.76, blue: 0.80, alpha: 1), h * 0.50, 34, 140, 0.15, -30),
            (SKColor(red: 0.36, green: 0.66, blue: 0.50, alpha: 1), h * 0.36, 26, 100, 0.3, -20),
            (SKColor(red: 0.26, green: 0.58, blue: 0.30, alpha: 1), h * 0.24, 20, 70, 0.5, -10)
        ]
        for (c, base, amp, wave, f, z) in specs {
            let n = hills(c, base: base, amp: amp, wave: wave, width: size.width + levelW * f + 300, z: z)
            addChild(n); layers.append((n, f))
        }
        let clouds = SKNode(); clouds.zPosition = -40
        for i in 0..<12 {
            let c = SKShapeNode(ellipseOf: CGSize(width: 110 + CGFloat(i % 3) * 40, height: 34))
            c.fillColor = SKColor.white.withAlphaComponent(0.8); c.strokeColor = .clear
            c.position = CGPoint(x: CGFloat(i) * 420, y: h * 0.72 + CGFloat(i % 4) * 22)
            clouds.addChild(c)
        }
        addChild(clouds); layers.append((clouds, 0.08))
    }

    private func addBlock(_ r: CGRect, dirt: SKColor, top: SKColor, solid: Bool = true) {
        let c = SKNode(); c.position = r.origin; c.zPosition = 1
        let d = SKSpriteNode(color: dirt, size: r.size); d.anchorPoint = .zero
        let g = SKSpriteNode(color: top, size: CGSize(width: r.width, height: 14)); g.anchorPoint = CGPoint(x: 0, y: 1)
        g.position = CGPoint(x: 0, y: r.height); g.zPosition = 1
        c.addChild(d); c.addChild(g); world.addChild(c)
        if solid { solids.append(r) }
    }

    private func addLum(_ p: CGPoint) {
        let n = SKSpriteNode(color: SKColor(red: 1, green: 0.85, blue: 0.1, alpha: 1), size: CGSize(width: 13, height: 13))
        n.zRotation = .pi / 4; n.position = p; n.zPosition = 6
        n.run(.repeatForever(.sequence([.scale(to: 1.25, duration: 0.45), .scale(to: 1.0, duration: 0.45)])))
        world.addChild(n); lums.append(n)
    }

    private func lumArc(_ x0: CGFloat, _ x1: CGFloat, base: CGFloat, height: CGFloat, count: Int) {
        for i in 0..<count {
            let t = CGFloat(i) / CGFloat(count - 1)
            addLum(CGPoint(x: x0 + (x1 - x0) * t, y: base + sin(t * .pi) * height))
        }
    }

    private func addEnemy(x: CGFloat, minX: CGFloat, maxX: CGFloat) {
        let n = SKSpriteNode(color: SKColor(red: 0.75, green: 0.2, blue: 0.2, alpha: 1), size: CGSize(width: 40, height: 34))
        n.anchorPoint = CGPoint(x: 0.5, y: 0); n.position = CGPoint(x: x, y: gTop); n.zPosition = 5
        for ex: CGFloat in [-8, 8] {
            let e = SKSpriteNode(color: .white, size: CGSize(width: 9, height: 11)); e.position = CGPoint(x: ex, y: 22); e.zPosition = 1
            let p = SKSpriteNode(color: .black, size: CGSize(width: 4, height: 5)); p.position = CGPoint(x: 1, y: 0); p.zPosition = 1
            e.addChild(p); n.addChild(e)
        }
        world.addChild(n)
        enemies.append(Enemy(node: n, minX: minX, maxX: maxX))
    }

    private func buildLevel() {
        let dirt = SKColor(red: 0.45, green: 0.30, blue: 0.16, alpha: 1)
        let grass = SKColor(red: 0.30, green: 0.68, blue: 0.22, alpha: 1)
        let stone = SKColor(red: 0.50, green: 0.50, blue: 0.52, alpha: 1)
        let stoneTop = SKColor(red: 0.42, green: 0.62, blue: 0.36, alpha: 1)

        for r in groundSegs {
            addBlock(CGRect(x: r.lowerBound, y: -300, width: r.upperBound - r.lowerBound, height: gTop + 300), dirt: dirt, top: grass)
        }
        for (cx, top) in [(400, 200), (650, 290), (1200, 220), (1450, 320), (1900, 270), (2125, 300), (2400, 210), (2700, 300), (3100, 250)] as [(CGFloat, CGFloat)] {
            let r = CGRect(x: cx - 70, y: top - 16, width: 140, height: 16)
            addBlock(r, dirt: dirt, top: grass, solid: false)
            oneWay.append(r)
            for k in 0..<3 { addLum(CGPoint(x: cx - 40 + CGFloat(k) * 40, y: top + 30)) }
        }
        // Wall-run wall
        addBlock(CGRect(x: 1700, y: gTop, width: 44, height: 316), dirt: stone, top: stoneTop)
        for k in 0..<3 { addLum(CGPoint(x: 1700 + CGFloat(k) * 20, y: 440)) }
        // Wall-jump shaft
        addBlock(CGRect(x: 3500, y: gTop, width: 40, height: 520), dirt: stone, top: stoneTop)
        addBlock(CGRect(x: 3660, y: gTop, width: 40, height: 520), dirt: stone, top: stoneTop)
        for k in 0..<5 { addLum(CGPoint(x: 3600, y: 150 + CGFloat(k) * 90)) }
        for k in 0..<3 { addLum(CGPoint(x: 3560 + CGFloat(k) * 40, y: 660)) }

        lumArc(950, 1090, base: gTop + 40, height: 90, count: 5)
        lumArc(2050, 2200, base: gTop + 40, height: 90, count: 5)
        lumArc(3050, 3150, base: gTop + 40, height: 90, count: 5)
        for k in 0..<6 { addLum(CGPoint(x: 200 + CGFloat(k) * 40, y: gTop + 30)) }

        addEnemy(x: 700, minX: 520, maxX: 900)
        addEnemy(x: 1300, minX: 1150, maxX: 1650)
        addEnemy(x: 2450, minX: 2250, maxX: 2950)
        addEnemy(x: 3300, minX: 3200, maxX: 3460)
    }

    // MARK: Helpers

    private func overlaps(_ a: CGRect, _ b: CGRect) -> Bool {
        a.minX < b.maxX && a.maxX > b.minX && a.minY < b.maxY && a.maxY > b.minY
    }

    private func approach(_ v: CGFloat, _ t: CGFloat, _ d: CGFloat) -> CGFloat {
        v < t ? min(v + d, t) : max(v - d, t)
    }

    private func box() -> CGRect {
        let top: CGFloat = isLow ? 4 : 34
        return CGRect(x: pos.x - 14, y: pos.y - 34, width: 28, height: 34 + top)
    }

    private func touching(_ side: CGFloat) -> Bool {
        let b = box().insetBy(dx: 0, dy: 6).offsetBy(dx: side * 3, dy: 0)
        return solids.contains { overlaps(b, $0) }
    }

    private func enemyRect(_ e: Enemy) -> CGRect {
        CGRect(x: e.node.position.x - 20, y: e.node.position.y, width: 40, height: 34)
    }

    private func unlock(_ t: Trophy) { Trophies.shared.unlock(t) }

    private func notifyHUD() { onHUD?(collected, lums.count, score) }

    // MARK: Life cycle

    private func hurt() {
        guard life == .alive else { return }
        life = .inflating; lifeTimer = 0.8
        vel = .zero; attack = nil; diving = false; slideTimer = 0
        rig.play(.inflate)
        unlock(.bubble)
        onHaptic?()
    }

    private func respawn() {
        life = .alive
        pos = lastSafe
        vel = .zero; onGround = false
        attack = nil; attackTimer = 0; diving = false; slideTimer = 0; chargeTime = 0; landTimer = 0
        invuln = 1.6
        rig.removeAction(forKey: "blink")
        rig.run(.repeat(.sequence([.fadeAlpha(to: 0.35, duration: 0.1), .fadeAlpha(to: 1, duration: 0.1)]), count: 8), withKey: "blink")
        rig.position = pos
        rig.play(.idle, force: true)
        snapCamera()
    }

    func resetGame() {
        lastSafe = CGPoint(x: 120, y: gTop + 36)
        score = 0; collected = 0; kills = 0; glideTotal = 0
        for l in lums where l.parent == nil { world.addChild(l) }
        for e in enemies {
            e.alive = true; e.node.removeAllActions()
            e.node.setScale(1); e.node.alpha = 1; e.node.zRotation = 0
            e.node.position.x = (e.minX + e.maxX) / 2
            if e.node.parent == nil { world.addChild(e.node) }
        }
        respawn(); notifyHUD()
    }

    // MARK: Loop

    override func update(_ currentTime: TimeInterval) {
        let dt: CGFloat = lastT == 0 ? 1.0 / 60.0 : CGFloat(min(1.0 / 30.0, currentTime - lastT))
        lastT = currentTime
        step(dt)
    }

    private func step(_ dt: CGFloat) {
        updateEnemies(dt)

        switch life {
        case .inflating:
            input.jumpPressed = false; input.attackPressed = false
            lifeTimer -= dt
            if lifeTimer <= 0 { life = .bubble; lifeTimer = 1.3; rig.play(.bubble) }
            updateCamera(dt); return
        case .bubble:
            input.jumpPressed = false; input.attackPressed = false
            lifeTimer -= dt; pos.y += 50 * dt; rig.position = pos
            if lifeTimer <= 0 { respawn() }
            updateCamera(dt); return
        case .alive: break
        }

        // Timers
        attackTimer = max(0, attackTimer - dt)
        if attackTimer == 0 { attack = nil }
        lockTimer = max(0, lockTimer - dt)
        landTimer = max(0, landTimer - dt)
        slideTimer = max(0, slideTimer - dt)
        wallJumpTimer = max(0, wallJumpTimer - dt)
        invuln = max(0, invuln - dt)
        victoryTimer = max(0, victoryTimer - dt)
        jumpBuffer -= dt; coyote -= dt

        let mx: CGFloat = abs(input.moveX) < 0.2 ? 0 : input.moveX
        let wasGround = onGround

        if input.attackPressed { input.attackPressed = false; startAttack() }

        let crouching = input.down && onGround && slideTimer <= 0 && attack == nil && !diving
        if onGround && input.runHeld && input.down && abs(vel.dx) > 260 && slideTimer <= 0 && attack == nil && !diving {
            slideTimer = 0.55; unlock(.slide)
        }
        isLow = crouching || slideTimer > 0

        // Charge
        if attack != nil && attack != .charged { chargeTime = 0 }
        if input.attackHeld && attack == nil && onGround && !diving {
            chargeTime += dt
        } else if !input.attackHeld {
            if chargeTime > 0.55 && onGround && attack == nil {
                attack = .charged; attackTimer = 0.42; forceRestart = true
                unlock(.chargedPunch); rig.swoosh(at: CGPoint(x: 40, y: 2), rot: 0, scale: 1.6); onHaptic?()
            }
            chargeTime = 0
        }
        if !onGround { chargeTime = 0 }

        // Horizontal
        if lockTimer > 0 {
        } else if slideTimer > 0 {
            let sgn: CGFloat = vel.dx >= 0 ? 1 : -1
            vel.dx = sgn * max(0, abs(vel.dx) - 520 * dt)
        } else if diving {
            vel.dx = 0
        } else {
            var speed: CGFloat = 0
            if mx != 0 {
                speed = abs(mx) > 0.55 ? 285 : 170
                if input.runHeld { speed = 430 }
                if crouching { speed = 80 }
                if chargeTime > 0.3 { speed = min(speed, 90) }
            }
            let target: CGFloat = (mx < 0 ? -1 : 1) * speed
            let acc: CGFloat = onGround ? (speed == 0 ? 3200 : 2600) : (speed == 0 ? 700 : 1600)
            vel.dx = approach(vel.dx, target, acc * dt)
            if mx != 0 { facing = mx < 0 ? -1 : 1 }
        }

        // Walls
        let pushing: CGFloat = (mx > 0 && touching(1)) ? 1 : ((mx < 0 && touching(-1)) ? -1 : 0)
        wallSide = onGround ? 0 : pushing
        if onGround && pushing == 0 { wallRunTime = 1.0 }

        // Jump
        if input.jumpPressed { jumpBuffer = 0.12; input.jumpPressed = false }
        if onGround { coyote = 0.1 }
        if jumpBuffer > 0 && !diving {
            if coyote > 0 {
                vel.dy = 610; onGround = false; coyote = 0; jumpBuffer = 0; slideTimer = 0
                onHaptic?()
            } else if wallSide != 0 {
                vel.dy = 600; vel.dx = -wallSide * 310; facing = -wallSide
                lockTimer = 0.22; wallJumpTimer = 0.4; jumpBuffer = 0
                unlock(.wallJump); onHaptic?()
            }
        }
        if !input.jumpHeld && vel.dy > 300 && lockTimer <= 0 { vel.dy = 300 }

        let wallRunning = input.runHeld && input.jumpHeld && pushing != 0 && wallRunTime > 0
            && vel.dy > -80 && attack == nil && lockTimer <= 0 && !diving
        let gliding = input.jumpHeld && !onGround && vel.dy < 0 && wallSide == 0
            && !wallRunning && !diving && attack == nil

        if wallRunning {
            vel.dy = 260; vel.dx = pushing * 60; wallRunTime -= dt
            wallRunActive += dt
            if wallRunActive > 0.3 { unlock(.wallRun) }
        } else {
            wallRunActive = 0
            if diving { vel.dy = -1000 }
            else {
                vel.dy -= 1500 * dt
                if wallSide != 0 && vel.dy < -120 { vel.dy = -120 }
                if gliding { vel.dy = max(vel.dy, -110); glideTotal += dt; if glideTotal > 3 { unlock(.helicopter) } }
                vel.dy = max(vel.dy, -900)
            }
        }

        let vyBefore = vel.dy
        move(dt)

        if onGround && !wasGround {
            if diving { diving = false; slam() }
            else if vyBefore < -420 { landTimer = 0.12 }
        }
        if pos.y < -250 { hurt(); return }
        if pos.x > 400 { unlock(.firstSteps) }

        if onGround, abs(pos.y - (gTop + 34)) < 2,
           groundSegs.contains(where: { pos.x > $0.lowerBound + 70 && pos.x < $0.upperBound - 70 }) {
            lastSafe = pos
        }

        // Attack hits
        if let a = attack {
            let r = attackRect(a)
            for e in enemies where e.alive && overlaps(r, enemyRect(e)) { kill(e) }
        }

        // Enemies contact
        let pb = box()
        for e in enemies where e.alive {
            let er = enemyRect(e)
            guard overlaps(pb, er) else { continue }
            if diving {
                kill(e)
            } else if vel.dy < -50 && (pos.y - 34) > er.midY - 4 {
                kill(e); vel.dy = 430; unlock(.stomp)
            } else if invuln <= 0 && attack == nil {
                hurt(); return
            }
        }

        // Lums
        for l in lums where l.parent != nil {
            let dx = l.position.x - pos.x, dy = l.position.y - pos.y
            if dx * dx + dy * dy < 900 {
                l.removeFromParent(); collected += 1; score += 10
                if collected >= 25 { unlock(.lums25) }
                if collected == lums.count { unlock(.allLums); victoryTimer = 2.5 }
                if collected > Settings.bestLums { Settings.bestLums = collected }
                notifyHUD()
            }
        }

        // Rig
        rig.position = pos
        rig.xScale = facing
        let act = pickAction(crouching: crouching, wallRunning: wallRunning, gliding: gliding)
        rig.play(act, force: forceRestart)
        forceRestart = false
        updateCamera(dt)
    }

    private func pickAction(crouching: Bool, wallRunning: Bool, gliding: Bool) -> RayAction {
        if diving { return .dive }
        if let a = attack {
            switch a {
            case .punch: return .punch
            case .kick: return .kick
            case .charged: return .chargePunch
            case .uppercut: return .uppercut
            }
        }
        if slideTimer > 0 { return .slide }
        if wallRunning { return .wallRun }
        if wallJumpTimer > 0 { return .wallJump }
        if !onGround {
            if wallSide != 0 && vel.dy < 0 { return .wallSlide }
            if gliding { return .glide }
            return vel.dy > 0 ? .jump : .fall
        }
        if landTimer > 0 { return .land }
        if chargeTime > 0.5 { return .charge }
        if crouching { return abs(vel.dx) > 10 ? .crouchWalk : .crouch }
        if victoryTimer > 0 { return .victory }
        let sp = abs(vel.dx)
        if sp > 330 { return .sprint }
        if sp > 220 { return .run }
        if sp > 20 { return .walk }
        return .idle
    }

    // MARK: Movement

    private func move(_ dt: CGFloat) {
        pos.x += vel.dx * dt
        pos.x = min(max(pos.x, 20), levelW - 20)
        var b = box()
        for s in solids where overlaps(b, s) {
            if vel.dx > 0 { pos.x = s.minX - 14 } else if vel.dx < 0 { pos.x = s.maxX + 14 }
            vel.dx = 0; b = box()
        }

        let prevBottom = pos.y - 34
        let falling = vel.dy <= 0
        pos.y += vel.dy * dt
        b = box()
        onGround = false
        for s in solids where overlaps(b, s) {
            if vel.dy <= 0 { pos.y = s.maxY + 34; onGround = true }
            else { pos.y = s.minY - (b.maxY - pos.y) }
            vel.dy = 0; b = box()
        }
        if falling && !onGround {
            for s in oneWay where overlaps(b, s) && prevBottom >= s.maxY - 2 {
                pos.y = s.maxY + 34; vel.dy = 0; onGround = true; break
            }
        }
    }

    // MARK: Combat

    private func startAttack() {
        guard life == .alive, attack == nil, !diving else { return }
        forceRestart = true
        if !onGround {
            if input.down { diving = true; vel.dx = 0; return }
            attack = .kick; attackTimer = 0.32
            unlock(.airKick); rig.swoosh(at: CGPoint(x: 30, y: -14), rot: -0.6)
        } else if input.up {
            attack = .uppercut; attackTimer = 0.38
            vel.dy = 340; onGround = false
            unlock(.uppercut); rig.swoosh(at: CGPoint(x: 14, y: 30), rot: 1.4)
        } else {
            attack = .punch; attackTimer = 0.28
            unlock(.firstPunch); rig.swoosh(at: CGPoint(x: 30, y: 2), rot: 0)
        }
        onHaptic?()
    }

    private func attackRect(_ a: GameAttack) -> CGRect {
        let f = facing
        func r(_ x0: CGFloat, _ x1: CGFloat, _ y0: CGFloat, _ y1: CGFloat) -> CGRect {
            let xa = pos.x + x0 * f, xb = pos.x + x1 * f
            return CGRect(x: min(xa, xb), y: pos.y + y0, width: abs(xb - xa), height: y1 - y0)
        }
        switch a {
        case .punch: return r(8, 62, -18, 24)
        case .kick: return r(8, 66, -34, 6)
        case .charged: return r(8, 100, -28, 34)
        case .uppercut: return r(-10, 40, -10, 70)
        }
    }

    private func slam() {
        landTimer = 0.28
        unlock(.groundPound)
        for e in enemies where e.alive
            && abs(e.node.position.x - pos.x) < 120 && abs(e.node.position.y - (pos.y - 34)) < 50 { kill(e) }
        let ring = SKShapeNode(circleOfRadius: 20)
        ring.strokeColor = .white; ring.lineWidth = 4
        ring.position = CGPoint(x: pos.x, y: pos.y - 30); ring.zPosition = 7
        world.addChild(ring)
        ring.run(.sequence([.group([.scale(to: 6, duration: 0.3), .fadeOut(withDuration: 0.3)]), .removeFromParent()]))
        onHaptic?()
    }

    private func kill(_ e: Enemy) {
        guard e.alive else { return }
        e.alive = false; score += 50; kills += 1
        e.node.run(.sequence([
            .group([.scale(to: 0.1, duration: 0.25), .rotate(byAngle: 6, duration: 0.25), .fadeOut(withDuration: 0.25)]),
            .removeFromParent()
        ]))
        if kills >= 5 { unlock(.hunter) }
        onHaptic?(); notifyHUD()
    }

    private func updateEnemies(_ dt: CGFloat) {
        for e in enemies where e.alive {
            e.node.position.x += e.dir * 55 * dt
            if e.node.position.x < e.minX { e.dir = 1 } else if e.node.position.x > e.maxX { e.dir = -1 }
            e.node.xScale = e.dir
        }
    }

    // MARK: Camera

    private func cameraTarget() -> CGPoint {
        let tx = min(max(pos.x - size.width * 0.4, 0), max(0, levelW - size.width))
        let ty = min(max(pos.y - size.height * 0.4, 0), 260)
        return CGPoint(x: -tx, y: -ty)
    }

    private func applyParallax() {
        for (n, f) in layers { n.position = CGPoint(x: world.position.x * f, y: world.position.y * f * 0.5) }
    }

    private func snapCamera() {
        world.position = cameraTarget()
        applyParallax()
    }

    private func updateCamera(_ dt: CGFloat) {
        let t = cameraTarget(), k = min(1, dt * 7)
        world.position.x += (t.x - world.position.x) * k
        world.position.y += (t.y - world.position.y) * k
        applyParallax()
    }
}
