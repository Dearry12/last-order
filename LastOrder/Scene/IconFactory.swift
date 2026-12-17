import UIKit
import SpriteKit

/// Factory yang merender SF Symbols menjadi `SKTexture` tajam dan menyimpan cache-nya
/// agar tidak ada pembuatan tekstur berulang saat render ulang papan.
enum IconFactory {
    private static var cache: [String: SKTexture] = [:]

    static func symbolTexture(
        systemName: String,
        pointSize: CGFloat,
        weight: UIImage.SymbolWeight = .bold,
        color: UIColor
    ) -> SKTexture? {
        let key = "\(systemName)_\(Int(pointSize.rounded()))_\(weight.rawValue)_\(color.description)"
        if let cached = cache[key] {
            return cached
        }
        let config = UIImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
        guard let image = UIImage(systemName: systemName, withConfiguration: config)?
            .withTintColor(color, renderingMode: .alwaysOriginal) else {
            return nil
        }

        let format = UIGraphicsImageRendererFormat()
        format.scale = 3.0
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        let rendered = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
        let texture = SKTexture(image: rendered)
        texture.filteringMode = .linear
        cache[key] = texture
        return texture
    }

    static func unitSymbolName(for classId: UnitClassId) -> String {
        switch classId {
        case .shieldGuard: return "shield.fill"
        case .lineLancer: return "arrow.up.right"
        case .sharpshooter: return "scope"
        case .shadowScout: return "bolt.fill"
        case .fieldMedic: return "cross.fill"
        }
    }

    static func enemySymbolName(for archetype: EnemyArchetypeId) -> String {
        switch archetype {
        case .lineCrawler: return "pawprint.fill"
        case .woodenRammer: return "hammer.fill"
        case .darkArcher: return "target"
        case .emberBearer: return "flame.fill"
        case .swiftRaider: return "wind"
        case .rubbleSapper: return "wrench.and.screwdriver.fill"
        case .ironKnight: return "shield.slash.fill"
        case .stoneCatapult: return "burst.fill"
        case .chainHunter: return "link"
        case .batteringGiant: return "crown.fill"
        }
    }
}
