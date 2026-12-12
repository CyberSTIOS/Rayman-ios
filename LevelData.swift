import SpriteKit

enum DecoMode { case none, grass, clouds }

struct LevelDef {
    let name: String
    let sky: String
    let skyColor: SKColor
    let far: String
    let farHeight: CGFloat      // fraction of screen height
    let farY: CGFloat           // fraction of screen height
    let farSparse: Bool
    let fill: String?
    let top: String?
    let deco: String?
    let decoMode: DecoMode
    let fillColor: SKColor
    let topColor: SKColor
    let width: CGFloat
    let goalX: CGFloat
    let ground: [ClosedRange<CGFloat>]
    let platforms: [(CGFloat, CGFloat)]          // centerX, top Y
    let walls: [CGRect]                          // x, y(unused), width, height (wall run walls)
    let shafts: [(CGFloat, CGFloat)]             // centerX, height (wall jump shafts)
    let enemies: [(CGFloat, CGFloat, CGFloat)]   // x, minX, maxX
}

enum Levels {
    private static func w(_ x: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x, y: 0, width: 44, height: h) }

    static let all: [LevelDef] = [
        LevelDef(name: "Jungle Run", sky: "l1_sky", skyColor: SKColor(red: 0.47, green: 0.78, blue: 0.93, alpha: 1),
                 far: "l1_far", farHeight: 0.55, farY: 0.18, farSparse: false,
                 fill: "l1_fill", top: nil, deco: "l1_deco", decoMode: .grass,
                 fillColor: SKColor(red: 0.30, green: 0.40, blue: 0.14, alpha: 1), topColor: SKColor(red: 0.30, green: 0.68, blue: 0.22, alpha: 1),
                 width: 4800, goalX: 4300,
                 ground: [-300...950, 1090...2050, 2200...3050, 3150...4800],
                 platforms: [(400, 200), (650, 290), (1200, 220), (1450, 320), (1900, 270), (2125, 300), (2400, 210), (2700, 300), (3100, 250)],
                 walls: [w(1700, 316)], shafts: [(3600, 520)],
                 enemies: [(700, 520, 900), (1300, 1150, 1650), (2450, 2250, 2950), (3300, 3200, 3400)]),

        LevelDef(name: "Emerald Ruins", sky: "l2_sky", skyColor: SKColor(red: 0.2, green: 0.6, blue: 0.6, alpha: 1),
                 far: "l2_far", farHeight: 0.55, farY: 0.15, farSparse: false,
                 fill: "l2_fill", top: "l2_top", deco: nil, decoMode: .none,
                 fillColor: SKColor(red: 0.12, green: 0.16, blue: 0.14, alpha: 1), topColor: SKColor(red: 0.2, green: 0.7, blue: 0.6, alpha: 1),
                 width: 4800, goalX: 4400,
                 ground: [-300...700, 820...1500, 1650...2400, 2520...3300, 3420...4800],
                 platforms: [(260, 200), (500, 300), (760, 250), (1000, 330), (1250, 250), (1580, 300), (1900, 230), (2100, 330), (2460, 270), (2800, 220), (3050, 320), (3360, 270)],
                 walls: [w(2200, 316)], shafts: [(3900, 520)],
                 enemies: [(500, 350, 680), (1000, 850, 1450), (1900, 1700, 2150), (2800, 2550, 3250), (3600, 3440, 3750)]),

        LevelDef(name: "Castle Walls", sky: "l3_sky", skyColor: SKColor(red: 0.7, green: 0.55, blue: 0.6, alpha: 1),
                 far: "l3_far", farHeight: 0.8, farY: 0.1, farSparse: true,
                 fill: "l3_fill", top: "l3_top", deco: nil, decoMode: .none,
                 fillColor: SKColor(red: 0.45, green: 0.25, blue: 0.2, alpha: 1), topColor: SKColor(red: 0.55, green: 0.55, blue: 0.58, alpha: 1),
                 width: 4800, goalX: 4450,
                 ground: [-300...600, 760...1300, 1450...2100, 2250...2800, 2950...3600, 3750...4800],
                 platforms: [(200, 220), (450, 300), (700, 360), (1050, 240), (1380, 330), (1700, 260), (2150, 340), (2420, 260), (2850, 330), (3300, 280), (3680, 330)],
                 walls: [w(1900, 330), w(3100, 330)], shafts: [(4100, 560)],
                 enemies: [(350, 200, 560), (950, 800, 1250), (1750, 1500, 1850), (2500, 2300, 2750), (3250, 3200, 3550), (4400, 4250, 4600)]),

        LevelDef(name: "Cloud Hop", sky: "l4_sky", skyColor: SKColor(red: 0.6, green: 0.6, blue: 0.9, alpha: 1),
                 far: "l4_far", farHeight: 0.6, farY: 0.15, farSparse: false,
                 fill: nil, top: "l4_top", deco: "l4_deco", decoMode: .clouds,
                 fillColor: SKColor(red: 0.86, green: 0.9, blue: 0.97, alpha: 1), topColor: SKColor.white,
                 width: 4800, goalX: 4450,
                 ground: [-300...500, 700...1000, 1250...1500, 1750...2100, 2350...2600, 2850...3300, 3550...4800],
                 platforms: [(600, 230), (850, 320), (1125, 250), (1400, 330), (1625, 260), (1900, 340), (2225, 250), (2725, 260), (3425, 250)],
                 walls: [w(2950, 300)], shafts: [(4100, 500)],
                 enemies: [(300, 150, 450), (850, 720, 980), (1375, 1270, 1480), (1900, 1770, 2080), (3200, 3080, 3280), (4500, 4300, 4700)]),

        LevelDef(name: "Night Thorns", sky: "l5_sky", skyColor: SKColor(red: 0.05, green: 0.1, blue: 0.3, alpha: 1),
                 far: "l5_far", farHeight: 0.85, farY: 0.05, farSparse: true,
                 fill: "l5_fill", top: "l5_top", deco: "l5_deco", decoMode: .clouds,
                 fillColor: SKColor(red: 0.04, green: 0.12, blue: 0.16, alpha: 1), topColor: SKColor(red: 0.5, green: 0.15, blue: 0.2, alpha: 1),
                 width: 4800, goalX: 4600,
                 ground: [-300...800, 950...1400, 1550...2300, 2450...2900, 3050...3800, 3950...4800],
                 platforms: [(300, 210), (600, 300), (1175, 250), (1750, 300), (2650, 260), (3250, 240), (3500, 330), (4100, 260)],
                 walls: [w(2000, 316), w(3300, 316)], shafts: [(4350, 560)],
                 enemies: [(400, 200, 750), (1100, 970, 1380), (1700, 1600, 1900), (2200, 2100, 2280), (2700, 2500, 2880), (3400, 3100, 3200), (3650, 3550, 3780)])
    ]
}
