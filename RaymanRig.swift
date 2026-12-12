import SpriteKit

enum RayAction: Hashable {
    case idle, walk, run, sprint, jump, fall, glide, land
    case punch, kick, charge, chargePunch, uppercut, dive
    case crouch, crouchWalk, slide, wallSlide, wallRun, wallJump
    case inflate, bubble, victory
}

enum Part: Int, CaseIterable {
    case backHand, backFoot, frontFoot, torso, head, hair, frontHand
}

struct T {
    var x: CGFloat = 0, y: CGFloat = 0, r: CGFloat = 0, sx: CGFloat = 1, sy: CGFloat = 1
    static func lerp(_ a: T, _ b: T, _ k: CGFloat) -> T {
        T(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k, r: a.r + (b.r - a.r) * k,
          sx: a.sx + (b.sx - a.sx) * k, sy: a.sy + (b.sy - a.sy) * k)
    }
}

struct Pose {
    var parts: [T]
    var bodyY: CGFloat = 0
    var bodyR: CGFloat = 0

    subscript(p: Part) -> T {
        get { parts[p.rawValue] }
        set { parts[p.rawValue] = newValue }
    }

    func mod(_ f: (inout Pose) -> Void) -> Pose {
        var c = self
        f(&c)
        return c
    }

    static func lerp(_ a: Pose, _ b: Pose, _ k: CGFloat) -> Pose {
        var o = a
        for i in 0..<a.parts.count { o.parts[i] = T.lerp(a.parts[i], b.parts[i], k) }
        o.bodyY = a.bodyY + (b.bodyY - a.bodyY) * k
        o.bodyR = a.bodyR + (b.bodyR - a.bodyR) * k
        return o
    }

    static let base: Pose = {
        var t = [T](repeating: T(), count: Part.allCases.count)
        t[Part.backHand.rawValue] = T(x: -15, y: -2)
        t[Part.frontHand.rawValue] = T(x: 16, y: -2)
        t[Part.backFoot.rawValue] = T(x: -9, y: -28)
        t[Part.frontFoot.rawValue] = T(x: 10, y: -28)
        t[Part.torso.rawValue] = T(x: 0, y: -6)
        t[Part.head.rawValue] = T(x: 4, y: 15)
        t[Part.hair.rawValue] = T(x: -9, y: 12)
        return Pose(parts: t)
    }()
}

struct Anim {
    var frames: [Pose]
    var fps: CGFloat
    var loop: Bool
}

enum Anims {
    static let lib: [RayAction: Anim] = build()

    private static func cycle(_ n: Int, stride s: CGFloat, lift l: CGFloat, arm a: CGFloat,
                              bob: CGFloat, lean: CGFloat) -> [Pose] {
        (0..<n).map { i in
            let ph = CGFloat(i) / CGFloat(n) * 2 * .pi
            var p = Pose.base
            p[.frontFoot].x += sin(ph) * s
            p[.frontFoot].y += max(0, cos(ph)) * l
            p[.frontFoot].r = sin(ph) * 0.25
            p[.backFoot].x -= sin(ph) * s
            p[.backFoot].y += max(0, -cos(ph)) * l
            p[.backFoot].r = -sin(ph) * 0.25
            p[.frontHand].x -= sin(ph) * a
            p[.backHand].x += sin(ph) * a
            p[.frontHand].y += cos(ph) * 1.5
            p[.backHand].y -= cos(ph) * 1.5
            p.bodyY = abs(sin(ph)) * bob
            p.bodyR = -lean
            p[.head].x += lean * 10
            p[.hair].r = lean * 1.6 + sin(ph * 2) * 0.05
            return p
        }
    }

    private static func crouched(_ p: Pose) -> Pose {
        p.mod {
            $0.bodyY -= 8
            $0[.torso].sy = 0.75
            $0[.head].y -= 4
            $0[.frontFoot].y += 8
            $0[.backFoot].y += 8
            $0[.frontHand].y += 2
            $0[.backHand].y += 2
        }
    }

    private static func build() -> [RayAction: Anim] {
        let b = Pose.base
        var d: [RayAction: Anim] = [:]

        d[.idle] = Anim(frames: [
            b,
            b.mod { $0.bodyY = 1.4; $0[.head].y += 0.8; $0[.hair].r = 0.06; $0[.frontHand].y -= 1; $0[.backHand].y -= 1 },
            b.mod { $0[.hair].r = -0.04 },
            b.mod { $0.bodyY = 0.7; $0[.hair].r = 0.03 }
        ], fps: 3, loop: true)

        d[.walk] = Anim(frames: cycle(8, stride: 7, lift: 6, arm: 7, bob: 2, lean: 0.03), fps: 14, loop: true)
        d[.run] = Anim(frames: cycle(8, stride: 11, lift: 9, arm: 11, bob: 3, lean: 0.12), fps: 20, loop: true)
        d[.sprint] = Anim(frames: cycle(8, stride: 14, lift: 11, arm: 13, bob: 3.5, lean: 0.28), fps: 26, loop: true)

        d[.crouch] = Anim(frames: [b, crouched(b)], fps: 24, loop: false)
        d[.crouchWalk] = Anim(frames: cycle(6, stride: 4, lift: 2, arm: 3, bob: 0, lean: 0).map { crouched($0) },
                              fps: 10, loop: true)

        d[.jump] = Anim(frames: [
            b.mod { $0[.torso].sy = 0.88; $0.bodyY = -2; $0[.frontFoot].y += 2; $0[.backFoot].y += 2 },
            b.mod {
                $0[.frontFoot].y += 6; $0[.backFoot].y += 3
                $0[.frontHand].x = 17; $0[.frontHand].y = 6
                $0[.backHand].x = -16; $0[.backHand].y = 4
                $0[.hair].r = -0.15
            }
        ], fps: 18, loop: false)

        d[.fall] = Anim(frames: [
            b.mod {
                $0[.frontFoot].y += 2; $0[.backFoot].y += 1
                $0[.frontHand].x = 18; $0[.frontHand].y = 8
                $0[.backHand].x = -17; $0[.backHand].y = 8
                $0[.hair].r = 0.2
            },
            b.mod {
                $0[.frontFoot].y += 3; $0[.backFoot].y += 2
                $0[.frontHand].x = 19; $0[.frontHand].y = 11
                $0[.backHand].x = -18; $0[.backHand].y = 11
                $0[.hair].r = 0.32
            }
        ], fps: 6, loop: true)

        d[.glide] = Anim(frames: (0..<4).map { i in
            let s: CGFloat = [0, 1, 0, -1][i]
            return b.mod {
                $0[.hair].x = 2; $0[.hair].y = 17; $0[.hair].r = 0
                $0[.frontHand].x = 21; $0[.frontHand].y = 4 + s * 3; $0[.frontHand].r = s * 0.15
                $0[.backHand].x = -20; $0[.backHand].y = 4 - s * 3; $0[.backHand].r = -s * 0.15
                $0[.frontFoot].y += 4; $0[.backFoot].y += 2
                $0.bodyY = s * 0.8
            }
        }, fps: 12, loop: true)

        d[.land] = Anim(frames: [
            b.mod {
                $0[.torso].sy = 0.8; $0.bodyY = -3; $0[.head].y -= 3
                $0[.frontFoot].y += 3; $0[.backFoot].y += 3
                $0[.frontHand].y += 2; $0[.backHand].y += 2
            },
            b
        ], fps: 14, loop: false)

        d[.punch] = Anim(frames: [
            b.mod { $0[.frontHand].x = 6; $0[.frontHand].y = 0; $0[.backHand].x = -18; $0.bodyR = 0.1; $0[.torso].r = 0.08 },
            b.mod { $0[.frontHand].x = 36; $0[.frontHand].y = 2; $0[.frontHand].sx = 1.45; $0[.backHand].x = -12; $0.bodyR = -0.1; $0[.torso].r = -0.1; $0[.head].x += 3 },
            b.mod { $0[.frontHand].x = 36; $0[.frontHand].y = 2; $0[.frontHand].sx = 1.45; $0[.backHand].x = -12; $0.bodyR = -0.1; $0[.torso].r = -0.1; $0[.head].x += 3 },
            b.mod { $0[.frontHand].x = 22; $0[.frontHand].sx = 1.1; $0.bodyR = -0.03 }
        ], fps: 16, loop: false)

        d[.kick] = Anim(frames: [
            b.mod { $0[.frontFoot].x = 14; $0[.frontFoot].y = -16; $0[.frontFoot].r = 0.3; $0[.backFoot].y += 3; $0[.frontHand].x = 4; $0[.backHand].x = -18 },
            b.mod {
                $0[.frontFoot].x = 32; $0[.frontFoot].y = -14; $0[.frontFoot].r = -0.55; $0[.frontFoot].sx = 1.35
                $0[.backFoot].x = -8; $0[.backFoot].y = -23
                $0[.frontHand].x = -4; $0[.frontHand].y = 6; $0[.backHand].x = -18; $0[.backHand].y = 6
                $0.bodyR = 0.12
            },
            b.mod {
                $0[.frontFoot].x = 32; $0[.frontFoot].y = -14; $0[.frontFoot].r = -0.55; $0[.frontFoot].sx = 1.35
                $0[.backFoot].x = -8; $0[.backFoot].y = -23
                $0[.frontHand].x = -4; $0[.frontHand].y = 6; $0[.backHand].x = -18; $0[.backHand].y = 6
                $0.bodyR = 0.12
            }
        ], fps: 18, loop: false)

        d[.charge] = Anim(frames: [
            b.mod { $0[.frontHand].x = -14; $0[.frontHand].y = 2; $0[.frontHand].sx = 1.15; $0[.backHand].x = -18; $0.bodyR = 0.1; $0.bodyY = 0 },
            b.mod { $0[.frontHand].x = -15; $0[.frontHand].y = 3; $0[.frontHand].sx = 1.2; $0[.backHand].x = -19; $0.bodyR = 0.14; $0.bodyY = 1; $0[.hair].r = 0.1 }
        ], fps: 18, loop: true)

        d[.chargePunch] = Anim(frames: [
            b.mod { $0[.frontHand].x = -16; $0[.frontHand].y = 2; $0[.frontHand].sx = 1.2; $0.bodyR = 0.18 },
            b.mod {
                $0[.frontHand].x = 46; $0[.frontHand].y = 2; $0[.frontHand].sx = 1.9; $0[.frontHand].sy = 1.5
                $0[.backHand].x = -10; $0.bodyR = -0.18; $0[.torso].r = -0.12; $0[.head].x += 4
                $0[.frontFoot].x += 6; $0[.backFoot].x -= 6
            },
            b.mod {
                $0[.frontHand].x = 46; $0[.frontHand].y = 2; $0[.frontHand].sx = 1.9; $0[.frontHand].sy = 1.5
                $0[.backHand].x = -10; $0.bodyR = -0.18; $0[.torso].r = -0.12; $0[.head].x += 4
                $0[.frontFoot].x += 6; $0[.backFoot].x -= 6
            },
            b.mod { $0[.frontHand].x = 26; $0[.frontHand].sx = 1.2; $0.bodyR = -0.05 }
        ], fps: 14, loop: false)

        d[.uppercut] = Anim(frames: [
            b.mod { $0[.frontHand].x = 14; $0[.frontHand].y = -14; $0.bodyR = 0.05; $0[.torso].sy = 0.9 },
            b.mod {
                $0[.frontHand].x = 14; $0[.frontHand].y = 40; $0[.frontHand].sx = 1.3; $0[.frontHand].sy = 1.4; $0[.frontHand].r = 0.2
                $0[.backHand].x = -14; $0[.backHand].y = 10
                $0[.frontFoot].y += 8; $0[.backFoot].y += 10; $0.bodyR = -0.1; $0[.head].y += 2
            },
            b.mod {
                $0[.frontHand].x = 14; $0[.frontHand].y = 40; $0[.frontHand].sx = 1.3; $0[.frontHand].sy = 1.4; $0[.frontHand].r = 0.2
                $0[.backHand].x = -14; $0[.backHand].y = 10
                $0[.frontFoot].y += 8; $0[.backFoot].y += 10; $0.bodyR = -0.1; $0[.head].y += 2
            }
        ], fps: 16, loop: false)

        d[.dive] = Anim(frames: [
            b.mod {
                $0[.frontHand].x = 6; $0[.frontHand].y = -42; $0[.frontHand].sx = 1.6; $0[.frontHand].sy = 1.4
                $0[.backHand].x = -6; $0[.backHand].y = -38
                $0[.frontFoot].x = 7; $0[.frontFoot].y = -12; $0[.backFoot].x = -7; $0[.backFoot].y = -12
                $0[.hair].sy = 1.2
            },
            b.mod {
                $0[.frontHand].x = 6; $0[.frontHand].y = -44; $0[.frontHand].sx = 1.7; $0[.frontHand].sy = 1.5
                $0[.backHand].x = -6; $0[.backHand].y = -40
                $0[.frontFoot].x = 7; $0[.frontFoot].y = -10; $0[.backFoot].x = -7; $0[.backFoot].y = -10
                $0[.hair].sy = 1.35
            }
        ], fps: 12, loop: true)

        d[.slide] = Anim(frames: [
            b.mod {
                $0.bodyR = 1.15; $0.bodyY = -10
                $0[.frontHand].x = 22; $0[.frontHand].y = 6; $0[.backHand].x = -10; $0[.backHand].y = 0
                $0[.frontFoot].x = 14; $0[.backFoot].x = -4
            }
        ], fps: 1, loop: false)

        d[.wallSlide] = Anim(frames: [
            b.mod { $0[.frontHand].x = 15; $0[.frontHand].y = 18; $0[.backHand].x = -4; $0[.backHand].y = 16; $0.bodyR = 0.08 },
            b.mod { $0[.frontHand].x = 15; $0[.frontHand].y = 20; $0[.backHand].x = -4; $0[.backHand].y = 18; $0.bodyR = 0.1; $0[.hair].r = 0.12 }
        ], fps: 5, loop: true)

        d[.wallRun] = Anim(frames: cycle(6, stride: 9, lift: 10, arm: 8, bob: 1, lean: 0).map { $0.mod { $0.bodyR = -0.25 } },
                           fps: 18, loop: true)

        d[.wallJump] = Anim(frames: (0...6).map { i in
            b.mod {
                $0.bodyR = -2 * .pi * CGFloat(i) / 6
                $0[.frontFoot].y += 8; $0[.backFoot].y += 8
                $0[.frontHand].y += 6; $0[.backHand].y += 6
            }
        }, fps: 16, loop: false)

        d[.victory] = Anim(frames: (0..<4).map { i in
            let s: CGFloat = [0, 1, 0, 1][i]
            return b.mod {
                $0[.frontHand].x = 14; $0[.frontHand].y = 34; $0[.frontHand].sx = 1.2
                $0[.backHand].x = -14; $0[.backHand].y = 34; $0[.backHand].sx = 1.2
                $0.bodyY = s * 4
                $0[.hair].r = s * 0.12 - 0.05
                $0[.frontFoot].y += s * 3; $0[.backFoot].y += s * 3
            }
        }, fps: 6, loop: true)

        return d
    }
}

final class RaymanRig: SKNode {
    private let body = SKNode()
    private let sprites: [SKSpriteNode] = Part.allCases.map { _ in SKSpriteNode() }
    private let collar = SKSpriteNode(), eyes = SKSpriteNode()
    private let ball = SKSpriteNode()
    private let slash = SKShapeNode()
    private(set) var current: RayAction = .idle

    private func s(_ p: Part) -> SKSpriteNode { sprites[p.rawValue] }

    override init() {
        super.init()
        body.zPosition = 4
        ball.zPosition = 9
        slash.zPosition = 8
        addChild(body); addChild(ball); addChild(slash)

        let zs: [Part: CGFloat] = [.backHand: -3, .backFoot: -2, .frontFoot: -1, .torso: 0, .head: 2, .frontHand: 3]
        for (p, z) in zs { s(p).zPosition = z; body.addChild(s(p)) }

        collar.zPosition = 1; s(.torso).addChild(collar)
        eyes.zPosition = 1; s(.head).addChild(eyes)
        s(.hair).zPosition = 2; s(.head).addChild(s(.hair))

        slash.path = UIBezierPath(arcCenter: .zero, radius: 20, startAngle: -0.8, endAngle: 0.8, clockwise: true).cgPath
        slash.strokeColor = SKColor.white.withAlphaComponent(0.85)
        slash.lineWidth = 4
        slash.fillColor = .clear
        slash.isHidden = true
        ball.isHidden = true

        bindAll()
        play(.idle, force: true)
    }
    required init?(coder: NSCoder) { fatalError() }

    private func bind(_ n: SKSpriteNode, _ key: String, h: CGFloat? = nil, w: CGFloat? = nil,
                      fb: SKColor, fbSize: CGSize) {
        if let t = Atlas.texture(key) {
            n.texture = t; n.color = .white; n.colorBlendFactor = 0
            let sz = t.size(); let ar = sz.width / max(1, sz.height)
            if let h = h { n.size = CGSize(width: h * ar, height: h) }
            else if let w = w { n.size = CGSize(width: w, height: w / ar) }
        } else {
            n.texture = nil; n.color = fb; n.colorBlendFactor = 1; n.size = fbSize
        }
    }

    private func bindAll() {
        bind(s(.torso), "torso", h: 25, fb: .purple, fbSize: CGSize(width: 18, height: 25))
        bind(collar, "collar", h: 13, fb: .red, fbSize: CGSize(width: 16, height: 13))
        bind(s(.head), "head", h: 26, fb: .orange, fbSize: CGSize(width: 34, height: 26))
        bind(eyes, "eyes", h: 11, fb: .white, fbSize: CGSize(width: 9, height: 11))
        bind(s(.hair), "hair", h: 18, fb: .yellow, fbSize: CGSize(width: 16, height: 18))
        bind(s(.frontHand), "fist", h: 14, fb: .white, fbSize: CGSize(width: 14, height: 14))
        bind(s(.backHand), "fist", h: 13, fb: .white, fbSize: CGSize(width: 13, height: 13))
        bind(s(.frontFoot), "foot", h: 11, fb: .yellow, fbSize: CGSize(width: 22, height: 11))
        bind(s(.backFoot), "foot", h: 11, fb: .yellow, fbSize: CGSize(width: 22, height: 11))
        bind(ball, "ball", w: 64, fb: .purple, fbSize: CGSize(width: 64, height: 64))
        collar.position = CGPoint(x: 0, y: 11)
        eyes.position = CGPoint(x: 3, y: 3)
    }

    func play(_ a: RayAction, force: Bool = false) {
        guard force || a != current else { return }
        current = a
        removeAction(forKey: "anim")
        s(.hair).removeAllActions()
        ball.removeAllActions()
        bindAll()
        body.isHidden = false
        ball.isHidden = true

        switch a {
        case .glide:
            let frames = ["heli1", "heli2", "heli3", "heli2"].compactMap { Atlas.texture($0) }
            bind(s(.hair), "heli1", w: 62, fb: .yellow, fbSize: CGSize(width: 62, height: 16))
            if !frames.isEmpty {
                s(.hair).run(.repeatForever(.animate(with: frames, timePerFrame: 1.0 / 24.0,
                                                     resize: false, restore: false)), withKey: "heli")
            }
            bind(s(.frontHand), "handOpen", h: 14, fb: .white, fbSize: CGSize(width: 18, height: 14))
            bind(s(.backHand), "handOpen", h: 13, fb: .white, fbSize: CGSize(width: 17, height: 13))
        case .inflate:
            body.isHidden = true; ball.isHidden = false
            ball.position = CGPoint(x: 0, y: -6); ball.setScale(0.55)
            let grow = SKAction.scale(to: 1.25, duration: 0.8); grow.timingMode = .easeOut
            ball.run(grow)
            return
        case .bubble:
            body.isHidden = true; ball.isHidden = false
            ball.position = CGPoint(x: 0, y: -6); ball.setScale(1.25)
            let up = SKAction.moveBy(x: 0, y: 6, duration: 0.5); up.timingMode = .easeInEaseOut
            ball.run(.repeatForever(.sequence([up, up.reversed()])))
            return
        default: break
        }

        guard let anim = Anims.lib[a] else { return }
        run(makeAction(anim), withKey: "anim")
    }

    private func makeAction(_ anim: Anim) -> SKAction {
        let n = anim.frames.count, fps = anim.fps
        if anim.loop {
            let period = TimeInterval(CGFloat(n) / fps)
            return .repeatForever(.customAction(withDuration: period) { [weak self] _, el in
                self?.apply(anim, el)
            })
        }
        let dur = max(0.01, TimeInterval(CGFloat(max(1, n - 1)) / fps))
        let last = anim.frames[n - 1]
        return .sequence([
            .customAction(withDuration: dur) { [weak self] _, el in self?.apply(anim, el) },
            .run { [weak self] in self?.render(last) }
        ])
    }

    private func apply(_ anim: Anim, _ el: CGFloat) {
        let n = anim.frames.count
        let f = el * anim.fps
        let i0: Int, i1: Int, k: CGFloat
        if anim.loop {
            let ff = f.truncatingRemainder(dividingBy: CGFloat(n))
            i0 = min(Int(ff), n - 1); i1 = (i0 + 1) % n; k = ff - CGFloat(i0)
        } else {
            let ff = min(f, CGFloat(n - 1))
            i0 = min(Int(ff), n - 1); i1 = min(i0 + 1, n - 1); k = ff - CGFloat(i0)
        }
        let e = k * k * (3 - 2 * k)
        render(Pose.lerp(anim.frames[i0], anim.frames[i1], e))
    }

    private func render(_ p: Pose) {
        for part in Part.allCases {
            let t = p[part], n = s(part)
            n.position = CGPoint(x: t.x, y: t.y)
            n.zRotation = t.r
            n.xScale = t.sx
            n.yScale = t.sy
        }
        body.position.y = p.bodyY
        body.zRotation = p.bodyR
    }

    func swoosh(at p: CGPoint, rot: CGFloat, scale: CGFloat = 1) {
        slash.removeAllActions()
        slash.position = p; slash.zRotation = rot; slash.setScale(scale)
        slash.alpha = 1; slash.isHidden = false
        slash.run(.sequence([.fadeOut(withDuration: 0.18), .hide()]))
    }
}
