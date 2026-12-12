import UIKit

final class MenuViewController: UIViewController {
    private let sky = CAGradientLayer()
    private let scenery = CALayer()
    private let panel = CAGradientLayer()
    private let titleLabel = UILabel(), subLabel = UILabel()
    private let playBtn = MenuButton(title: "Play", gold: true)
    private let prevBtn = MenuButton(title: "◀", gold: true)
    private let nextBtn = MenuButton(title: "▶", gold: true)
    private var levelIndex = min(Settings.lastLevel, Levels.all.count - 1)
    private let trophyBtn = MenuButton(title: "Trophies")
    private let optionsBtn = MenuButton(title: "Options")
    private let resetBtn = MenuButton(title: "Reset data")
    private let statusBox = UIView(), statusLabel = UILabel()
    private let versionLabel = UILabel()

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        sky.colors = [UIColor(red: 0.72, green: 0.88, blue: 0.95, alpha: 1).cgColor,
                      UIColor(red: 0.85, green: 0.93, blue: 0.88, alpha: 1).cgColor]
        view.layer.addSublayer(sky)
        view.layer.addSublayer(scenery)

        panel.colors = [UIColor(white: 0, alpha: 0.78).cgColor, UIColor(white: 0, alpha: 0).cgColor]
        panel.startPoint = CGPoint(x: 0, y: 0.5); panel.endPoint = CGPoint(x: 1, y: 0.5)
        view.layer.addSublayer(panel)

        titleLabel.attributedText = NSAttributedString(string: "RAYMAN", attributes: [
            .font: UIFont(name: "AvenirNext-Heavy", size: 46) ?? UIFont.boldSystemFont(ofSize: 46),
            .foregroundColor: UIColor(red: 1, green: 0.62, blue: 0.1, alpha: 1),
            .strokeColor: UIColor(red: 0.5, green: 0.08, blue: 0.05, alpha: 1),
            .strokeWidth: -6
        ])
        subLabel.attributedText = NSAttributedString(string: "ADVENTURE", attributes: [
            .font: UIFont(name: "AvenirNext-Heavy", size: 22) ?? UIFont.boldSystemFont(ofSize: 22),
            .foregroundColor: UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1),
            .strokeColor: UIColor(red: 0.5, green: 0.08, blue: 0.05, alpha: 1),
            .strokeWidth: -5
        ])
        view.addSubview(titleLabel); view.addSubview(subLabel)

        for b in [playBtn, prevBtn, nextBtn, trophyBtn, optionsBtn, resetBtn] { view.addSubview(b) }
        prevBtn.addTarget(self, action: #selector(prevLevel), for: .touchUpInside)
        nextBtn.addTarget(self, action: #selector(nextLevel), for: .touchUpInside)
        updatePlayTitle()
        playBtn.addTarget(self, action: #selector(playTapped), for: .touchUpInside)
        trophyBtn.addTarget(self, action: #selector(trophiesTapped), for: .touchUpInside)
        optionsBtn.addTarget(self, action: #selector(optionsTapped), for: .touchUpInside)
        resetBtn.addTarget(self, action: #selector(resetTapped), for: .touchUpInside)

        statusBox.backgroundColor = UIColor(red: 0.12, green: 0.2, blue: 0.1, alpha: 0.85)
        statusBox.layer.borderColor = UIColor(red: 0.5, green: 0.85, blue: 0.3, alpha: 1).cgColor
        statusBox.layer.borderWidth = 2; statusBox.layer.cornerRadius = 6
        statusLabel.numberOfLines = 2
        statusLabel.textColor = UIColor(red: 0.75, green: 1, blue: 0.5, alpha: 1)
        statusLabel.font = .systemFont(ofSize: 12, weight: .bold)
        statusBox.addSubview(statusLabel); view.addSubview(statusBox)

        versionLabel.text = "Version 0.1.0"
        versionLabel.textColor = .white
        versionLabel.font = .systemFont(ofSize: 12, weight: .bold)
        versionLabel.textAlignment = .right
        view.addSubview(versionLabel)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshStatus()
    }

    private func refreshStatus() { updatePlayTitle() }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let w = view.bounds.width, h = view.bounds.height, s = view.safeAreaInsets
        sky.frame = view.bounds
        panel.frame = CGRect(x: 0, y: 0, width: w * 0.42, height: h)
        drawScenery(w: w, h: h)

        let left = s.left + 24
        let bw = min(240, w * 0.32)
        titleLabel.sizeToFit(); subLabel.sizeToFit()
        titleLabel.frame.origin = CGPoint(x: left, y: max(s.top, 0) + 12)
        subLabel.frame.origin = CGPoint(x: left + 4, y: titleLabel.frame.maxY - 6)

        let bh: CGFloat = min(44, h * 0.11), gap: CGFloat = 12
        var y = max(subLabel.frame.maxY + 14, h * 0.36)
        let ab: CGFloat = 36
        prevBtn.frame = CGRect(x: left, y: y, width: ab, height: bh)
        nextBtn.frame = CGRect(x: left + bw - ab, y: y, width: ab, height: bh)
        playBtn.frame = CGRect(x: left + ab + 6, y: y, width: bw - 2 * ab - 12, height: bh)
        y += bh + gap
        for b in [trophyBtn, optionsBtn, resetBtn] {
            b.frame = CGRect(x: left, y: y, width: bw, height: bh)
            y += bh + gap
        }
        let sh: CGFloat = 44
        statusBox.frame = CGRect(x: left, y: h - max(s.bottom, 0) - sh - 12, width: bw, height: sh)
        statusLabel.frame = statusBox.bounds.insetBy(dx: 8, dy: 3)
        versionLabel.frame = CGRect(x: w - s.right - 160, y: h - max(s.bottom, 0) - 28, width: 148, height: 18)
    }

    private func drawScenery(w: CGFloat, h: CGFloat) {
        scenery.sublayers?.forEach { $0.removeFromSuperlayer() }
        scenery.frame = view.bounds

        func hill(_ y: CGFloat, _ amp: CGFloat, _ wave: CGFloat, _ color: UIColor) {
            let p = UIBezierPath()
            p.move(to: CGPoint(x: 0, y: h))
            p.addLine(to: CGPoint(x: 0, y: y))
            var x: CGFloat = 0
            while x <= w + 10 { p.addLine(to: CGPoint(x: x, y: y + sin(x / wave) * amp)); x += 8 }
            p.addLine(to: CGPoint(x: w, y: h)); p.close()
            let l = CAShapeLayer(); l.path = p.cgPath; l.fillColor = color.cgColor
            scenery.addSublayer(l)
        }
        func oval(_ r: CGRect, _ color: UIColor) {
            let l = CAShapeLayer(); l.path = UIBezierPath(ovalIn: r).cgPath; l.fillColor = color.cgColor
            scenery.addSublayer(l)
        }

        hill(h * 0.50, 22, 120, UIColor(red: 0.62, green: 0.78, blue: 0.80, alpha: 1))
        hill(h * 0.62, 16, 90, UIColor(red: 0.38, green: 0.62, blue: 0.48, alpha: 1))

        // Tree
        let tx = w * 0.62, ty = h * 0.82
        let trunk = CAShapeLayer()
        trunk.path = UIBezierPath(roundedRect: CGRect(x: tx - 18, y: h * 0.42, width: 36, height: ty - h * 0.42), cornerRadius: 14).cgPath
        trunk.fillColor = UIColor(red: 0.50, green: 0.45, blue: 0.34, alpha: 1).cgColor
        scenery.addSublayer(trunk)
        let blobs: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (-110, 0, 120, 70), (-40, -40, 150, 80), (50, -30, 150, 80), (100, 10, 120, 70), (-10, 20, 170, 70), (-70, 30, 130, 60)
        ]
        for (i, b) in blobs.enumerated() {
            let g: CGFloat = 0.55 + CGFloat(i % 3) * 0.08
            oval(CGRect(x: tx + b.0 - b.2 / 2, y: h * 0.34 + b.1, width: b.2, height: b.3),
                 UIColor(red: 0.35, green: g + 0.1, blue: 0.2, alpha: 1))
        }

        hill(h * 0.80, 12, 70, UIColor(red: 0.26, green: 0.58, blue: 0.24, alpha: 1))
        hill(h * 0.90, 8, 50, UIColor(red: 0.18, green: 0.46, blue: 0.18, alpha: 1))
    }

    private func updatePlayTitle() {
        let locked = levelIndex >= Settings.unlockedLevels
        playBtn.setTitle(locked ? "🔒 Level \(levelIndex + 1)" : "Play \(levelIndex + 1)", for: .normal)
        playBtn.alpha = locked ? 0.55 : 1
        playBtn.titleLabel?.font = UIFont(name: "AvenirNext-Heavy", size: 17) ?? .boldSystemFont(ofSize: 17)
        statusLabel.text = "✓ \(Levels.all[levelIndex].name)\nTrophies \(Trophies.shared.count)/\(Trophy.allCases.count) • Best Lums \(Settings.bestLums)"
    }

    @objc private func prevLevel() { levelIndex = (levelIndex + Levels.all.count - 1) % Levels.all.count; updatePlayTitle() }
    @objc private func nextLevel() { levelIndex = (levelIndex + 1) % Levels.all.count; updatePlayTitle() }

    @objc private func playTapped() {
        guard levelIndex < Settings.unlockedLevels else { return }
        Settings.lastLevel = levelIndex
        let vc = GameViewController(levelIndex: levelIndex)
        vc.modalPresentationStyle = .fullScreen
        present(vc, animated: true)
    }

    @objc private func trophiesTapped() {
        let vc = TrophiesViewController()
        vc.modalPresentationStyle = .fullScreen
        present(vc, animated: true)
    }

    @objc private func optionsTapped() {
        let vc = OptionsViewController()
        vc.modalPresentationStyle = .fullScreen
        present(vc, animated: true)
    }

    @objc private func resetTapped() {
        let a = UIAlertController(title: "Reset data?", message: "Trophies and best score will be erased.", preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        a.addAction(UIAlertAction(title: "Reset", style: .destructive) { [weak self] _ in
            Trophies.shared.reset(); Settings.bestLums = 0; Settings.lastLevel = 0; self?.levelIndex = 0; self?.refreshStatus()
        })
        present(a, animated: true)
    }
}
