import UIKit

private func styledBackButton(_ target: Any, _ action: Selector) -> MenuButton {
    let b = MenuButton(title: "Back")
    b.addTarget(target, action: action, for: .touchUpInside)
    return b
}

final class TrophiesViewController: UIViewController, UITableViewDataSource {
    private let table = UITableView()
    private let titleLabel = UILabel()
    private lazy var backBtn = styledBackButton(self, #selector(close))

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.08, green: 0.14, blue: 0.10, alpha: 1)
        titleLabel.text = "🏆 Trophies  \(Trophies.shared.count)/\(Trophy.allCases.count)"
        titleLabel.textColor = UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1)
        titleLabel.font = UIFont(name: "AvenirNext-Heavy", size: 24) ?? .boldSystemFont(ofSize: 24)
        table.dataSource = self
        table.backgroundColor = .clear
        table.separatorColor = UIColor(white: 1, alpha: 0.12)
        table.allowsSelection = false
        view.addSubview(titleLabel); view.addSubview(table); view.addSubview(backBtn)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let s = view.safeAreaInsets, w = view.bounds.width, h = view.bounds.height
        titleLabel.frame = CGRect(x: s.left + 20, y: 12, width: w * 0.6, height: 36)
        backBtn.frame = CGRect(x: w - s.right - 120, y: 10, width: 100, height: 38)
        table.frame = CGRect(x: s.left, y: 56, width: w - s.left - s.right, height: h - 56)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { Trophy.allCases.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "c") ?? UITableViewCell(style: .subtitle, reuseIdentifier: "c")
        let t = Trophy.allCases[indexPath.row]
        let ok = Trophies.shared.isUnlocked(t)
        cell.backgroundColor = .clear
        cell.textLabel?.text = (ok ? "🏆 " : "🔒 ") + t.title
        cell.textLabel?.textColor = ok ? UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1) : UIColor(white: 0.6, alpha: 1)
        cell.textLabel?.font = .systemFont(ofSize: 17, weight: .heavy)
        cell.detailTextLabel?.text = t.detail
        cell.detailTextLabel?.textColor = UIColor(white: ok ? 0.9 : 0.5, alpha: 1)
        return cell
    }

    @objc private func close() { dismiss(animated: true) }
}

final class OptionsViewController: UIViewController {
    private let hapticSwitch = UISwitch(), fpsSwitch = UISwitch(), slider = UISlider()
    private let titleLabel = UILabel()
    private var rows: [(UILabel, UIView)] = []
    private lazy var backBtn = styledBackButton(self, #selector(close))

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.08, green: 0.14, blue: 0.10, alpha: 1)
        titleLabel.text = "Options"
        titleLabel.textColor = UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1)
        titleLabel.font = UIFont(name: "AvenirNext-Heavy", size: 24) ?? .boldSystemFont(ofSize: 24)
        view.addSubview(titleLabel); view.addSubview(backBtn)

        hapticSwitch.isOn = Settings.haptics
        hapticSwitch.addTarget(self, action: #selector(hapticChanged), for: .valueChanged)
        fpsSwitch.isOn = Settings.showFPS
        fpsSwitch.addTarget(self, action: #selector(fpsChanged), for: .valueChanged)
        slider.minimumValue = 0.3; slider.maximumValue = 1
        slider.value = Float(Settings.controlOpacity)
        slider.addTarget(self, action: #selector(opacityChanged), for: .valueChanged)

        for (text, control) in [("Haptics", hapticSwitch as UIView), ("Show FPS", fpsSwitch), ("Control opacity", slider)] {
            let l = UILabel(); l.text = text; l.textColor = .white
            l.font = .systemFont(ofSize: 18, weight: .bold)
            view.addSubview(l); view.addSubview(control)
            rows.append((l, control))
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let s = view.safeAreaInsets, w = view.bounds.width
        titleLabel.frame = CGRect(x: s.left + 20, y: 12, width: 300, height: 36)
        backBtn.frame = CGRect(x: w - s.right - 120, y: 10, width: 100, height: 38)
        var y: CGFloat = 80
        for (l, c) in rows {
            l.frame = CGRect(x: s.left + 24, y: y, width: 200, height: 32)
            if c is UISlider { c.frame = CGRect(x: s.left + 240, y: y, width: 260, height: 32) }
            else { c.frame.origin = CGPoint(x: s.left + 240, y: y) }
            y += 56
        }
    }

    @objc private func hapticChanged() { Settings.haptics = hapticSwitch.isOn }
    @objc private func fpsChanged() { Settings.showFPS = fpsSwitch.isOn }
    @objc private func opacityChanged() { Settings.controlOpacity = CGFloat(slider.value) }
    @objc private func close() { dismiss(animated: true) }
}
