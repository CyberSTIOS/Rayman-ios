import UIKit
import SpriteKit

final class GameViewController: UIViewController {
    private let skView = SKView()
    private let levelIndex: Int
    private let scene: GameScene
    private let headIcon = UIImageView()
    private var scenePresented = false
    private var userPaused = false

    private let joystick = JoystickView()
    private let attackBtn = BubbleButton(glyph: "👊", badge: "X")
    private let jumpBtn = BubbleButton(glyph: "⬆︎", badge: "A")
    private let runBtn = BubbleButton(glyph: "💨", badge: "RT")
    private let backBtn = BubbleButton(glyph: "↩︎", badge: "B")
    private let pauseBtn = BubbleButton(glyph: "⏸", badge: "")
    private let logBtn = BubbleButton(glyph: "📜", badge: "")
    private let gearBtn = BubbleButton(glyph: "⚙️", badge: "")

    private let lumLabel = UILabel(), scoreLabel = UILabel()
    private let toast = UILabel(), pausedLabel = UILabel()
    private let impact = UIImpactFeedbackGenerator(style: .light)

    init(levelIndex: Int) {
        self.levelIndex = levelIndex
        self.scene = GameScene(level: Levels.all[levelIndex])
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        view.isMultipleTouchEnabled = true

        skView.ignoresSiblingOrder = true
        skView.preferredFramesPerSecond = 60
        skView.shouldCullNonVisibleNodes = true
        skView.showsFPS = Settings.showFPS
        scene.scaleMode = .resizeFill
        view.addSubview(skView)

        joystick.isMultipleTouchEnabled = false
        view.addSubview(joystick)
        for b in [attackBtn, jumpBtn, runBtn, backBtn, pauseBtn, logBtn, gearBtn] { view.addSubview(b) }

        for l in [lumLabel, scoreLabel] {
            l.textColor = .white
            l.font = UIFont(name: "AvenirNext-Heavy", size: 16) ?? .boldSystemFont(ofSize: 16)
            l.layer.shadowColor = UIColor.black.cgColor; l.layer.shadowOpacity = 0.8
            l.layer.shadowRadius = 2; l.layer.shadowOffset = .zero
            view.addSubview(l)
        }
        toast.textAlignment = .center; toast.textColor = .white
        toast.font = .systemFont(ofSize: 15, weight: .heavy)
        toast.backgroundColor = UIColor(red: 0.1, green: 0.3, blue: 0.1, alpha: 0.92)
        toast.layer.cornerRadius = 10; toast.layer.masksToBounds = true; toast.alpha = 0
        view.addSubview(toast)

        pausedLabel.text = "PAUSED"; pausedLabel.textAlignment = .center; pausedLabel.textColor = .white
        pausedLabel.font = UIFont(name: "AvenirNext-Heavy", size: 40) ?? .boldSystemFont(ofSize: 40)
        pausedLabel.isHidden = true
        view.addSubview(pausedLabel)

        headIcon.image = Atlas.uiImage("ui_bar_rayman_a1")
        headIcon.contentMode = .scaleAspectFit
        view.addSubview(headIcon)
        bindControls()
        scene.onComplete = { [weak self] l, t, sc in self?.levelComplete(l, t, sc) }

        scene.onHUD = { [weak self] l, t, s in
            self?.lumLabel.text = "🟡 \(l)/\(t)"
            self?.scoreLabel.text = "SCORE \(s)"
        }
        scene.onHaptic = { [weak self] in
            if Settings.haptics { self?.impact.impactOccurred() }
        }
        NotificationCenter.default.addObserver(self, selector: #selector(trophyUnlocked(_:)),
                                               name: Trophies.unlockedNotification, object: nil)
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    private func bindControls() {
        joystick.onChange = { [weak self] v in
            guard let self = self else { return }
            self.scene.input.moveX = v.dx
            self.scene.input.down = v.dy > 0.55
            self.scene.input.up = v.dy < -0.55
        }
        jumpBtn.onDown = { [weak self] in self?.scene.input.jumpHeld = true; self?.scene.input.jumpPressed = true }
        jumpBtn.onUp = { [weak self] in self?.scene.input.jumpHeld = false }
        attackBtn.onDown = { [weak self] in self?.scene.input.attackHeld = true; self?.scene.input.attackPressed = true }
        attackBtn.onUp = { [weak self] in self?.scene.input.attackHeld = false }
        runBtn.onDown = { [weak self] in self?.scene.input.runHeld = true }
        runBtn.onUp = { [weak self] in self?.scene.input.runHeld = false }
        backBtn.onDown = { [weak self] in self?.askExit() }
        pauseBtn.onDown = { [weak self] in self?.togglePause() }
        logBtn.onDown = { [weak self] in self?.open(TrophiesViewController()) }
        gearBtn.onDown = { [weak self] in self?.open(OptionsViewController()) }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        skView.isPaused = userPaused
        skView.showsFPS = Settings.showFPS
        let a = Settings.controlOpacity
        for v in [joystick, attackBtn, jumpBtn, runBtn, backBtn] { v.alpha = a }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let w = view.bounds.width, h = view.bounds.height, s = view.safeAreaInsets
        skView.frame = view.bounds
        if !scenePresented && w > 0 {
            scenePresented = true
            scene.size = skView.bounds.size
            skView.presentScene(scene)
        }

        func place(_ v: UIView, _ cx: CGFloat, _ cy: CGFloat, _ d: CGFloat) {
            v.bounds = CGRect(x: 0, y: 0, width: d, height: d)
            v.center = CGPoint(x: cx, y: cy)
        }

        let dA = h * 0.22, dX = h * 0.18, dRT = h * 0.16, dB = h * 0.14
        let right = w - s.right
        let aX = right - dA / 2 - h * 0.04
        let aY = h - max(s.bottom, 0) - dA / 2 - h * 0.04
        place(jumpBtn, aX, aY, dA)
        place(runBtn, aX - dA / 2 - dRT / 2 - h * 0.03, aY + h * 0.01, dRT)
        place(attackBtn, aX - h * 0.14, aY - h * 0.19, dX)
        place(backBtn, min(aX + h * 0.14, right - dB / 2 - 4), aY - h * 0.19, dB)

        let jy = h * 0.3
        joystick.frame = CGRect(x: 0, y: jy, width: w * 0.5, height: h - jy)
        let baseD = h * 0.36
        joystick.layoutStick(center: CGPoint(x: s.left + baseD / 2 + h * 0.06,
                                             y: joystick.bounds.height - max(s.bottom, 0) - baseD / 2 - h * 0.05),
                             baseSize: baseD, knobSize: h * 0.17)

        let td = max(40, h * 0.11)
        let ty = max(s.top, 0) + td / 2 + 8
        place(pauseBtn, w * 0.54, ty, td)
        place(logBtn, w * 0.54 - td - 12, ty, td)
        place(gearBtn, right - td / 2 - 10, ty, td)

        let hs = max(40, h * 0.12)
        headIcon.frame = CGRect(x: s.left + 10, y: max(s.top, 0) + 6, width: hs, height: hs)
        lumLabel.frame = CGRect(x: headIcon.frame.maxX + 6, y: max(s.top, 0) + 8, width: 160, height: 22)
        scoreLabel.frame = CGRect(x: headIcon.frame.maxX + 6, y: max(s.top, 0) + 30, width: 200, height: 22)
        toast.frame = CGRect(x: (w - 340) / 2, y: h * 0.2, width: 340, height: 40)
        pausedLabel.frame = CGRect(x: 0, y: h * 0.4, width: w, height: 60)
    }

    private func levelComplete(_ l: Int, _ t: Int, _ sc: Int) {
        Settings.unlockedLevels = max(Settings.unlockedLevels, levelIndex + 2)
        if Settings.unlockedLevels > Levels.all.count || levelIndex + 1 == Levels.all.count { Trophies.shared.unlock(.allLevels) }
        skView.isPaused = true
        let a = UIAlertController(title: "Level complete!", message: "Lums \(l)/\(t)   Score \(sc)", preferredStyle: .alert)
        if levelIndex + 1 < Levels.all.count {
            a.addAction(UIAlertAction(title: "Next level", style: .default) { [weak self] _ in
                guard let self = self else { return }
                Settings.lastLevel = self.levelIndex + 1
                let vc = GameViewController(levelIndex: self.levelIndex + 1)
                vc.modalPresentationStyle = .fullScreen
                let presenter = self.presentingViewController
                self.dismiss(animated: false) { presenter?.present(vc, animated: false) }
            })
        }
        a.addAction(UIAlertAction(title: "Replay", style: .default) { [weak self] _ in
            guard let self = self else { return }
            self.scene.resetGame(); self.skView.isPaused = self.userPaused
        })
        a.addAction(UIAlertAction(title: "Menu", style: .cancel) { [weak self] _ in self?.dismiss(animated: true) })
        present(a, animated: true)
    }

    private func togglePause() {
        userPaused.toggle()
        skView.isPaused = userPaused
        pausedLabel.isHidden = !userPaused
        pauseBtn.subviews.compactMap { $0 as? UILabel }.first?.text = userPaused ? "▶︎" : "⏸"
    }

    private func open(_ vc: UIViewController) {
        skView.isPaused = true
        vc.modalPresentationStyle = .fullScreen
        present(vc, animated: true)
    }

    private func askExit() {
        skView.isPaused = true
        let a = UIAlertController(title: "Back to menu?", message: nil, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Stay", style: .cancel) { [weak self] _ in
            guard let self = self else { return }
            self.skView.isPaused = self.userPaused
        })
        a.addAction(UIAlertAction(title: "Menu", style: .destructive) { [weak self] _ in
            self?.dismiss(animated: true)
        })
        present(a, animated: true)
    }

    @objc private func trophyUnlocked(_ n: Notification) {
        guard let t = n.object as? Trophy else { return }
        toast.text = "🏆 \(t.title)"
        toast.layer.removeAllAnimations()
        toast.alpha = 0
        UIView.animate(withDuration: 0.25, animations: { self.toast.alpha = 1 }) { _ in
            UIView.animate(withDuration: 0.4, delay: 1.8, options: [], animations: { self.toast.alpha = 0 })
        }
    }
}
