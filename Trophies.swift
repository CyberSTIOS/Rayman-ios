import UIKit

enum Trophy: String, CaseIterable {
    case firstSteps, firstPunch, airKick, chargedPunch, uppercut, groundPound
    case helicopter, wallJump, wallRun, slide, stomp, hunter, lums25, allLums, bubble, levelDone, allLevels

    var title: String {
        switch self {
        case .firstSteps: return "First Steps"
        case .firstPunch: return "Knuckle Sandwich"
        case .airKick: return "Flying Kick"
        case .chargedPunch: return "Super Punch"
        case .uppercut: return "Sky Fist"
        case .groundPound: return "Ground Pound"
        case .helicopter: return "Hair Copter"
        case .wallJump: return "Wall Hopper"
        case .wallRun: return "Wall Runner"
        case .slide: return "Slide Master"
        case .stomp: return "Head Bounce"
        case .hunter: return "Toad Hunter"
        case .lums25: return "Lum Collector"
        case .allLums: return "Lum Master"
        case .bubble: return "Pop!"
        case .levelDone: return "Adventurer"
        case .allLevels: return "Legend"
        }
    }

    var detail: String {
        switch self {
        case .firstSteps: return "Run through the first meadow."
        case .firstPunch: return "Land your first punch."
        case .airKick: return "Kick while airborne."
        case .chargedPunch: return "Hold attack, then release to spin your fist."
        case .uppercut: return "Hold up and attack on the ground."
        case .groundPound: return "Hold down and attack in the air."
        case .helicopter: return "Glide for 3 seconds in total."
        case .wallJump: return "Jump off a wall."
        case .wallRun: return "Run up a wall with RT + Jump."
        case .slide: return "Sprint and push down to slide."
        case .stomp: return "Bounce on an enemy's head."
        case .hunter: return "Defeat 5 enemies."
        case .lums25: return "Collect 25 Lums."
        case .allLums: return "Collect every Lum in the level."
        case .bubble: return "Turn into a bubble."
        case .levelDone: return "Reach the flag in any level."
        case .allLevels: return "Complete all 5 levels."
        }
    }
}

final class Trophies {
    static let shared = Trophies()
    static let unlockedNotification = Notification.Name("TrophyUnlocked")
    private let key = "trophies.unlocked"
    private(set) var unlocked: Set<String>

    private init() {
        unlocked = Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
    }

    func isUnlocked(_ t: Trophy) -> Bool { unlocked.contains(t.rawValue) }
    var count: Int { unlocked.count }

    func unlock(_ t: Trophy) {
        guard !unlocked.contains(t.rawValue) else { return }
        unlocked.insert(t.rawValue)
        UserDefaults.standard.set(Array(unlocked), forKey: key)
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: Trophies.unlockedNotification, object: t)
        }
    }

    func reset() {
        UserDefaults.standard.removeObject(forKey: "s.levels")
        unlocked.removeAll()
        UserDefaults.standard.removeObject(forKey: key)
    }
}

enum Settings {
    private static let d = UserDefaults.standard

    static var haptics: Bool {
        get { d.object(forKey: "s.haptics") as? Bool ?? true }
        set { d.set(newValue, forKey: "s.haptics") }
    }
    static var showFPS: Bool {
        get { d.object(forKey: "s.fps") as? Bool ?? false }
        set { d.set(newValue, forKey: "s.fps") }
    }
    static var controlOpacity: CGFloat {
        get { CGFloat(d.object(forKey: "s.opacity") as? Double ?? 0.9) }
        set { d.set(Double(newValue), forKey: "s.opacity") }
    }
    static var unlockedLevels: Int {
        get { max(1, d.integer(forKey: "s.levels")) }
        set { d.set(newValue, forKey: "s.levels") }
    }
    static var lastLevel: Int {
        get { d.integer(forKey: "s.lastLevel") }
        set { d.set(newValue, forKey: "s.lastLevel") }
    }
    static var bestLums: Int {
        get { d.integer(forKey: "s.bestLums") }
        set { d.set(newValue, forKey: "s.bestLums") }
    }
}
