import SpriteKit

// MARK: - Сохранения (UserDefaults)

enum RLSave {
    static let totalTeensies = 700                       // «104/700» в хабе
    private static let d = UserDefaults.standard

    static var rescued: Set<String> {
        get { Set(d.stringArray(forKey: "rl_rescued") ?? []) }
        set { d.set(Array(newValue), forKey: "rl_rescued") }
    }
    static var totalLums: Int {
        get { d.integer(forKey: "rl_lums") }
        set { d.set(newValue, forKey: "rl_lums") }
    }
    @discardableResult
    static func rescue(_ id: String) -> Bool {
        var r = rescued
        let isNew = r.insert(id).inserted
        if isNew { rescued = r }
        return isNew
    }
    static func rescued(inLevel l: Int) -> Int { rescued.filter { $0.hasPrefix("l\(l)_") }.count }
}

// MARK: - Данные миров и уровней (сюда добавляются новые картины)

struct RLLevel { let id: Int; let title: String; let teensies: Int; let locked: Bool }
struct RLWorld { let id: Int; let title: String; let levels: [RLLevel] }

enum RLData {
    static let worlds: [RLWorld] = [
        RLWorld(id: 0, title: "Малютки в опасности", levels: [
            RLLevel(id: 1, title: "Давным-давно", teensies: 5, locked: false),
            RLLevel(id: 2, title: "Лесная тропа", teensies: 5, locked: true),
            RLLevel(id: 3, title: "Заброшенный замок", teensies: 5, locked: true)
        ])
    ]
    static func level(_ id: Int) -> RLLevel? { worlds.flatMap { $0.levels }.first { $0.id == id } }
    static func world(_ id: Int) -> RLWorld? { worlds.first { $0.id == id } }
}

// MARK: - Навигация между сценами

enum RLDest { case main, world(Int), level(Int) }

enum RLNav {
    /// Ключ картины, рядом с которой Рэйман появится в следующей галерее ("w0", "l1", "back").
    static var spawn: String?

    static func go(_ d: RLDest, from scene: SKScene) {
        guard let view = scene.view else { return }
        let next: SKScene
        switch d {
        case .main: next = GalleryScene(size: scene.size, world: nil)
        case .world(let w): next = GalleryScene(size: scene.size, world: w)
        case .level(let l): next = ForestLevelScene(size: scene.size, level: l)
        }
        next.scaleMode = .aspectFill
        view.presentScene(next, transition: .fade(withDuration: 0.4))
    }
}
