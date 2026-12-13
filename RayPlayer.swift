import SpriteKit
import UIKit

// MARK: - Ввод

struct PadInput {
    var move: CGFloat = 0                    // -1...1
    var crouch = false
    var jumpHeld = false, jumpPressed = false
    var attackHeld = false, attackReleased = false
}

/// Экранный стик + кнопки. Добавляется ребёнком камеры (координаты от центра экрана).
final class Pad: SKNode {
    private let base = SKShapeNode(circleOfRadius: 54), knob = SKShapeNode(circleOfRadius: 25)
    private let jumpB = SKShapeNode(circleOfRadius: 36), atkB = SKShapeNode(circleOfRadius: 32)
    private var stickT: UITouch?, jumpT: UITouch?, atkT: UITouch?
    private(set) var input = PadInput()
    var enabled = true

    override init() {
        super.init()
        zPosition = 900
        base.fillColor = UIColor.white.withAlphaComponent(0.12)
        base.strokeColor = UIColor.white.withAlphaComponent(0.35)
        knob.fillColor = UIColor.white.withAlphaComponent(0.4)
        knob.strokeColor = .clear
        style(jumpB, "✕", UIColor(red: 0.2, green: 0.55, blue: 0.95, alpha: 0.55))
        style(atkB, "○", UIColor(red: 0.95, green: 0.3, blue: 0.3, alpha: 0.55))
        for n in [base, knob, jumpB, atkB] as [SKNode] { addChild(n) }
    }
    required init?(coder: NSCoder) { fatalError() }

    private func style(_ b: SKShapeNode, _ t: String, _ c: UIColor) {
        b.fillColor = c
        b.strokeColor = UIColor.white.withAlphaComponent(0.6)
        b.lineWidth = 2
        b.addChild(FX.label(t, 26))
    }

    func layout(_ size: CGSize) {
        let w = size.width / 2, h = size.height / 2
        base.position = CGPoint(x: -w + 95, y: -h + 95)
        knob.position = base.position
        jumpB.position = CGPoint(x: w - 75, y: -h + 85)
        atkB.position = CGPoint(x: w - 165, y: -h + 60)
    }

    func began(_ touches: Set<UITouch>, in node: SKNode) {
        for t in touches {
            let p = t.location(in: node)
            if jumpT == nil, hypot(p.x - jumpB.position.x, p.y - jumpB.position.y) < 48 {
                jumpT = t; input.jumpHeld = true; input.jumpPressed = true
            } else if atkT == nil, hypot(p.x - atkB.position.x, p.y - atkB.position.y) < 44 {
                atkT = t; input.attackHeld = true
            } else if stickT == nil, p.x < 0 {
                stickT = t; moveStick(p)
            }
        }
    }

    func moved(_ touches: Set<UITouch>, in node: SKNode) {
        for t in touches where t === stickT { moveStick(t.location(in: node)) }
    }

    func ended(_ touches: Set<UITouch>) {
        for t in touches {
            if t === stickT { stickT = nil; knob.position = base.position; input.move = 0; input.crouch = false }
            if t === jumpT { jumpT = nil; input.jumpHeld = false }
            if t === atkT { atkT = nil; input.attackHeld = false; input.attackReleased = true }
        }
    }

    private func moveStick(_ p: CGPoint) {
        let dx = p.x - base.position.x, dy = p.y - base.position.y
        let r: CGFloat = 40
        let d = min(hypot(dx, dy), r)
        let a = atan2(dy, dx)
        knob.position = CGPoint(x: base.position.x + cos(a) * d, y: base.position.y + sin(a) * d)
        let nx = cos(a) * d / r
        input.move = abs(nx) < 0.2 ? 0 : nx
        input.crouch = (sin(a) * d / r) < -0.6
    }

    /// Забрать ввод за кадр (одноразовые нажатия обнуляются).
    func take() -> PadInput {
        let i = enabled ? input : PadInput()
        input.jumpPressed = false
        input.attackReleased = false
        return i
    }
}

// MARK: - Игрок

final class RayPlayer: SKNode {
    enum Event { case jump, land, punch, chargePunch, kick }

    let rig = RaymanRig()
    private let k: CGFloat = 0.85                 // масштаб Рэймана на экране
    let footOffset: CGFloat = 29                  // от центра до подошв
    var vel = CGVector.zero
    var onGround = false
    var facing: CGFloat = 1
    var locked = false                            // сцена блокирует управление
    var invulnerable: CGFloat = 0
    var onEvent: ((Event) -> Void)?

    private(set) var attackId = 0
    private(set) var attackKind: RayAction = .punch
    private var atkTimer: CGFloat = 0, hold: CGFloat = 0, landTimer: CGFloat = 0
    private var runTime: CGFloat = 0, coyote: CGFloat = 0, jumpBuf: CGFloat = 0

    private let dust = RayPlayer.emitter(FX.dot, UIColor(red: 0.95, green: 0.9, blue: 0.75, alpha: 1), 0.45, 0.45, 0.5, false)
    private let trail = RayPlayer.emitter(FX.star, UIColor(red: 1, green: 0.95, blue: 0.6, alpha: 1), 0.5, 0.3, 0.9, true)

    override init() {
        super.init()
        rig.setScale(k)
        addChild(rig)
        dust.position = CGPoint(x: 0, y: -footOffset)
        dust.zPosition = -1
        dust.emissionAngle = .pi / 2
        dust.emissionAngleRange = .pi
        dust.particleSpeed = 25
        dust.particleSpeedRange = 15
        dust.particlePositionRange = CGVector(dx: 10, dy: 2)
        trail.position = CGPoint(x: 0, y: 4)
        trail.zPosition = -1
        trail.particlePositionRange = CGVector(dx: 16, dy: 22)
        addChild(dust)
        addChild(trail)
    }
    required init?(coder: NSCoder) { fatalError() }

    private static func emitter(_ tex: SKTexture, _ color: UIColor, _ life: CGFloat, _ scale: CGFloat,
                                _ alpha: CGFloat, _ add: Bool) -> SKEmitterNode {
        let e = SKEmitterNode()
        e.particleTexture = tex
        e.particleBirthRate = 0
        e.particleLifetime = life
        e.particleLifetimeRange = life * 0.4
        e.particleScale = scale
        e.particleScaleRange = scale * 0.4
        e.particleScaleSpeed = -scale / life * 0.6
        e.particleAlpha = alpha
        e.particleAlphaSpeed = -alpha / life
        e.particleColor = color
        e.particleColorBlendFactor = 1
        e.particleBlendMode = add ? .add : .alpha
        return e
    }

    /// Частицы остаются в мире, а не едут вместе с Рэйманом.
    func setWorld(_ w: SKNode) {
        dust.targetNode = w
        trail.targetNode = w
    }

    var bodyRect: CGRect { CGRect(x: position.x - 13, y: position.y - footOffset, width: 26, height: 62) }

    /// Зона удара перед Рэйманом (nil, если сейчас не бьёт).
    var attackRect: CGRect? {
        guard atkTimer > 0 else { return nil }
        let reach: CGFloat = attackKind == .chargePunch ? 110 : (attackKind == .kick ? 50 : 60)
        let x0 = facing > 0 ? position.x + 4 : position.x - 4 - reach
        return CGRect(x: x0, y: position.y - 25, width: reach, height: 56)
    }

    func bounce() { vel.dy = 480; onGround = false }

    func respawn(at p: CGPoint) {
        position = p
        vel = .zero
        locked = false
        invulnerable = 1.6
        rig.play(.idle, force: true)
    }

    func update(_ dt: CGFloat, _ inp: PadInput, floorY: CGFloat, platforms: [CGRect], minX: CGFloat, maxX: CGFloat) {
        if invulnerable > 0 {
            invulnerable -= dt
            rig.alpha = Int(invulnerable * 14) % 2 == 0 ? 0.35 : 1
        } else { rig.alpha = 1 }
        guard !locked else { dust.particleBirthRate = 0; trail.particleBirthRate = 0; return }

        if atkTimer > 0 { atkTimer -= dt }
        if landTimer > 0 { landTimer -= dt }

        // --- удары: тап = удар/пинок, долгое удержание = суперудар
        if inp.attackHeld { hold = min(hold + dt, 2) }
        let charging = inp.attackHeld && hold > 0.22 && onGround && atkTimer <= 0
        if inp.attackReleased && atkTimer <= 0 {
            attackId += 1
            if !onGround { attackKind = .kick; atkTimer = 0.32; onEvent?(.kick) }
            else if hold >= 0.55 { attackKind = .chargePunch; atkTimer = 0.45; onEvent?(.chargePunch) }
            else { attackKind = .punch; atkTimer = 0.28; onEvent?(.punch) }
        }
        if !inp.attackHeld { hold = 0 }

        // --- горизонталь
        let lockMove = charging || (atkTimer > 0 && attackKind == .chargePunch && onGround)
        let crouching = inp.crouch && onGround && !lockMove
        let mag = abs(inp.move)
        if inp.move != 0 && !lockMove {
            runTime = (mag > 0.8 && onGround) ? runTime + dt : max(0, runTime - dt * 2)
            let top: CGFloat = crouching ? 80 : (mag > 0.8 ? (runTime > 1.2 ? 330 : 255) : 150)
            let target: CGFloat = (inp.move > 0 ? 1 : -1) * top
            vel.dx += (target - vel.dx) * min(1, 12 * dt)
            facing = inp.move > 0 ? 1 : -1
        } else {
            runTime = 0
            vel.dx *= pow(lockMove ? 0.0001 : 0.0005, dt)
            if abs(vel.dx) < 6 { vel.dx = 0 }
        }

        // --- прыжок (буфер нажатия + «койот-тайм»), парение при удержании
        coyote = onGround ? 0.1 : max(0, coyote - dt)
        jumpBuf = inp.jumpPressed ? 0.12 : max(0, jumpBuf - dt)
        if jumpBuf > 0 && coyote > 0 && !crouching && !lockMove {
            vel.dy = 640; onGround = false; coyote = 0; jumpBuf = 0
            onEvent?(.jump)
        }
        if !inp.jumpHeld && vel.dy > 260 { vel.dy *= pow(0.02, dt) }
        let gliding = inp.jumpHeld && !onGround && vel.dy < 0
        if gliding { vel.dy = max(vel.dy, -105) }
        vel.dy = max(vel.dy - 1500 * dt, -900)

        // --- движение и столкновения
        let prevBottom = position.y - footOffset
        position.x = min(max(position.x + vel.dx * dt, minX), maxX)
        position.y += vel.dy * dt
        var landed = false
        if vel.dy <= 0 {
            let bottom = position.y - footOffset
            for r in platforms where position.x > r.minX - 8 && position.x < r.maxX + 8 {
                if prevBottom >= r.maxY - 2 && bottom <= r.maxY {
                    position.y = r.maxY + footOffset; vel.dy = 0; landed = true; break
                }
            }
            if !landed && bottom <= floorY {
                position.y = floorY + footOffset; vel.dy = 0; landed = true
            }
        }
        let wasAir = !onGround
        onGround = landed
        if landed && wasAir { landTimer = 0.14; onEvent?(.land) }

        // --- анимация
        rig.xScale = facing * k
        let act: RayAction
        if atkTimer > 0 { act = attackKind }
        else if charging { act = .charge }
        else if onGround {
            if crouching { act = abs(vel.dx) > 8 ? .crouchWalk : .crouch }
            else if landTimer > 0 { act = .land }
            else if abs(vel.dx) > 300 { act = .sprint }
            else if abs(vel.dx) > 200 { act = .run }
            else if abs(vel.dx) > 8 { act = .walk }
            else { act = .idle }
        } else { act = gliding ? .glide : (vel.dy > 0 ? .jump : .fall) }
        rig.play(act)

        // --- следы движения
        dust.particleBirthRate = (onGround && abs(vel.dx) > 200) ? (abs(vel.dx) > 300 ? 55 : 30) : 0
        trail.particleBirthRate = (!onGround && (vel.dy > 0 || gliding)) ? 40 : (abs(vel.dx) > 300 ? 25 : 0)
    }
}
