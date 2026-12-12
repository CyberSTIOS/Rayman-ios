import SpriteKit
import UIKit

enum Atlas {
    private static var images: [String: CGImage] = [:]
    private static var cache: [String: SKTexture] = [:]

    // Normalized rects, origin top-left
    private static let crops: [String: (sheet: String, rect: CGRect)] = [
        "hair":     ("rayman_a1", CGRect(x: 0.005, y: 0.012, width: 0.128, height: 0.148)),
        "head":     ("rayman_a1", CGRect(x: 0.212, y: 0.074, width: 0.196, height: 0.150)),
        "eyes":     ("rayman_a1", CGRect(x: 0.347, y: 0.012, width: 0.070, height: 0.088)),
        "torso":    ("rayman_a1", CGRect(x: 0.350, y: 0.200, width: 0.128, height: 0.176)),
        "collar":   ("rayman_a1", CGRect(x: 0.060, y: 0.228, width: 0.142, height: 0.112)),
        "fist":     ("rayman_a1", CGRect(x: 0.212, y: 0.248, width: 0.108, height: 0.124)),
        "handOpen": ("rayman_a1", CGRect(x: 0.805, y: 0.216, width: 0.180, height: 0.128)),
        "foot":     ("rayman_a1", CGRect(x: 0.010, y: 0.386, width: 0.178, height: 0.090)),
        "heli1":    ("rayman_a1", CGRect(x: 0.728, y: 0.008, width: 0.240, height: 0.062)),
        "heli2":    ("rayman_a1", CGRect(x: 0.728, y: 0.076, width: 0.240, height: 0.060)),
        "heli3":    ("rayman_a1", CGRect(x: 0.728, y: 0.150, width: 0.240, height: 0.066)),
        "ball":     ("rayman_g1", CGRect(x: 0.350, y: 0.350, width: 0.630, height: 0.630))
    ]

    private static func image(_ name: String) -> CGImage? {
        if let i = images[name] { return i }
        var img = UIImage(named: name)?.cgImage
        if img == nil, let u = Bundle.main.url(forResource: name, withExtension: "png") {
            img = UIImage(contentsOfFile: u.path)?.cgImage
        }
        if let img = img { images[name] = img }
        return img
    }

    static func texture(_ key: String) -> SKTexture? {
        if let c = cache[key] { return c }
        guard let spec = crops[key], let img = image(spec.sheet) else { return nil }
        let w = CGFloat(img.width), h = CGFloat(img.height)
        let r = CGRect(x: spec.rect.minX * w, y: spec.rect.minY * h,
                       width: spec.rect.width * w, height: spec.rect.height * h)
            .integral.intersection(CGRect(x: 0, y: 0, width: w, height: h))
        guard !r.isNull, r.width > 2, r.height > 2, let sub = img.cropping(to: r) else { return nil }
        let t = SKTexture(cgImage: sub)
        t.filteringMode = .linear
        cache[key] = t
        return t
    }
}
