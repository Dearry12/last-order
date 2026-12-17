import SpriteKit
import UIKit

enum TileHighlightState: Equatable {
    case none
    case moveReachable
    case attackReachable
    case selected
    case previewTarget
    case previewCollision
    case onboardingPulse
}

/// Visual satu petak pada papan grid taktis dengan ikon vektor tegas, gradasi Jurang,
/// serta penanda nonwarna (ikon target merah, retak benturan, gerigi perangkap).
final class TileNode: SKNode {
    let coord: GridCoord
    private let baseShape: SKShapeNode
    private let overlayNode: SKShapeNode
    private let dangerOverlay: SKNode
    private let terrainIconNode: SKNode
    private let relicRing: SKShapeNode
    private var tileSize: CGFloat

    init(tile: GridTile, size: CGFloat, highContrast: Bool) {
        self.coord = tile.coord
        self.tileSize = size
        let inset: CGFloat = 2.0
        let rect = CGRect(x: -size / 2 + inset, y: -size / 2 + inset, width: size - inset * 2, height: size - inset * 2)

        baseShape = SKShapeNode(rect: rect, cornerRadius: 5)
        baseShape.lineWidth = highContrast ? 1.5 : 1.0

        overlayNode = SKShapeNode(rect: rect, cornerRadius: 5)
        overlayNode.fillColor = .clear
        overlayNode.strokeColor = .clear
        overlayNode.lineWidth = 2.0
        overlayNode.zPosition = 2.5

        dangerOverlay = SKNode()
        dangerOverlay.zPosition = 3
        dangerOverlay.isHidden = true

        terrainIconNode = SKNode()
        terrainIconNode.zPosition = 1.5

        relicRing = SKShapeNode(circleOfRadius: size * 0.16)
        relicRing.strokeColor = ColorPalette.commander
        relicRing.fillColor = ColorPalette.commander.withAlphaComponent(0.28)
        relicRing.lineWidth = 1.8
        relicRing.position = CGPoint(x: size * 0.25, y: -size * 0.25)
        relicRing.zPosition = 4
        relicRing.isHidden = true

        super.init()

        addChild(baseShape)
        addChild(terrainIconNode)
        addChild(overlayNode)
        addChild(dangerOverlay)
        addChild(relicRing)

        update(tile: tile, highContrast: highContrast)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) tidak didukung")
    }

    func update(tile: GridTile, highContrast: Bool) {
        let border = highContrast ? ColorPalette.panelBorderHighContrast : ColorPalette.panelBorder
        baseShape.strokeColor = border

        switch tile.terrain {
        case .gate:
            baseShape.fillColor = UIColor(hex: 0x1A2232)
            baseShape.strokeColor = ColorPalette.commander.withAlphaComponent(0.75)
        case .wall:
            baseShape.fillColor = UIColor(hex: 0x202736)
            baseShape.strokeColor = ColorPalette.textSecondary.withAlphaComponent(highContrast ? 0.65 : 0.45)
        case .rubble:
            baseShape.fillColor = UIColor(hex: 0x191D26)
        case .trap:
            baseShape.fillColor = ColorPalette.panelSurface
        case .pit:
            baseShape.fillColor = ColorPalette.pit
            baseShape.strokeColor = UIColor(hex: 0x2B1A1F)
        case .fire:
            baseShape.fillColor = ColorPalette.warning.withAlphaComponent(0.26)
            baseShape.strokeColor = ColorPalette.warning
        case .exit:
            baseShape.fillColor = ColorPalette.safe.withAlphaComponent(0.20)
            baseShape.strokeColor = ColorPalette.safe
        case .open:
            baseShape.fillColor = (tile.x + tile.y) % 2 == 0
                ? ColorPalette.panelSurface
                : UIColor(hex: 0x10141C)
        }

        relicRing.isHidden = tile.droppedGearIds.isEmpty
        rebuildTerrainIcon(tile: tile)
    }

    private func rebuildTerrainIcon(tile: GridTile) {
        terrainIconNode.removeAllChildren()
        let s = tileSize

        switch tile.terrain {
        case .gate:
            // Pilar gerbang emas + ikon perisai benteng
            let bar = SKShapeNode(rectOf: CGSize(width: 4, height: s * 0.72), cornerRadius: 2)
            bar.fillColor = ColorPalette.commander.withAlphaComponent(0.85)
            bar.strokeColor = .clear
            bar.position = CGPoint(x: -s * 0.34, y: 0)
            terrainIconNode.addChild(bar)

            if let tex = IconFactory.symbolTexture(systemName: "shield.lefthalf.filled", pointSize: s * 0.32, weight: .semibold, color: ColorPalette.commander.withAlphaComponent(0.55)) {
                let sprite = SKSpriteNode(texture: tex)
                sprite.position = CGPoint(x: s * 0.04, y: 0)
                terrainIconNode.addChild(sprite)
            }

        case .wall:
            // Bingkai benteng tinggi (inner bevel) + ikon perisai tipis
            let inner = SKShapeNode(rectOf: CGSize(width: s * 0.78, height: s * 0.78), cornerRadius: 4)
            inner.fillColor = UIColor(hex: 0x263042).withAlphaComponent(0.65)
            inner.strokeColor = ColorPalette.textSecondary.withAlphaComponent(0.35)
            inner.lineWidth = 1.2
            terrainIconNode.addChild(inner)

            if let tex = IconFactory.symbolTexture(systemName: "shield", pointSize: s * 0.30, weight: .light, color: ColorPalette.tactical.withAlphaComponent(0.55)) {
                let sprite = SKSpriteNode(texture: tex)
                sprite.position = CGPoint(x: 0, y: 0)
                terrainIconNode.addChild(sprite)
            }

        case .rubble:
            // Batu retak tegas (2 bongkahan + garis retak tajam)
            let bigStone = CGMutablePath()
            bigStone.move(to: CGPoint(x: -s * 0.30, y: -s * 0.18))
            bigStone.addLine(to: CGPoint(x: -s * 0.18, y: s * 0.22))
            bigStone.addLine(to: CGPoint(x: s * 0.12, y: s * 0.28))
            bigStone.addLine(to: CGPoint(x: s * 0.30, y: s * 0.02))
            bigStone.addLine(to: CGPoint(x: s * 0.22, y: -s * 0.26))
            bigStone.closeSubpath()
            let stoneNode = SKShapeNode(path: bigStone)
            stoneNode.fillColor = UIColor(hex: 0x353E4F)
            stoneNode.strokeColor = ColorPalette.textSecondary.withAlphaComponent(0.55)
            stoneNode.lineWidth = 1.4
            terrainIconNode.addChild(stoneNode)

            let crack = CGMutablePath()
            crack.move(to: CGPoint(x: -s * 0.05, y: s * 0.24))
            crack.addLine(to: CGPoint(x: -s * 0.02, y: s * 0.04))
            crack.addLine(to: CGPoint(x: s * 0.10, y: -s * 0.04))
            crack.addLine(to: CGPoint(x: s * 0.04, y: -s * 0.22))
            let crackNode = SKShapeNode(path: crack)
            crackNode.strokeColor = ColorPalette.background
            crackNode.lineWidth = 2.0
            terrainIconNode.addChild(crackNode)

        case .trap:
            // Gerigi besi logam (rahang perangkap terbuka)
            let armed = tile.trapState?.armed ?? false
            let color = armed ? ColorPalette.warning : ColorPalette.neutral.withAlphaComponent(0.45)

            let ring = SKShapeNode(circleOfRadius: s * 0.24)
            ring.fillColor = armed ? ColorPalette.warning.withAlphaComponent(0.14) : .clear
            ring.strokeColor = color
            ring.lineWidth = 1.6
            terrainIconNode.addChild(ring)

            let teeth = CGMutablePath()
            let count = 6
            let rInner = s * 0.11
            let rOuter = s * 0.24
            for i in 0..<count {
                let angle = CGFloat(i) * (.pi * 2.0 / CGFloat(count))
                let aL = angle - 0.18
                let aR = angle + 0.18
                teeth.move(to: CGPoint(x: cos(aL) * rOuter, y: sin(aL) * rOuter))
                teeth.addLine(to: CGPoint(x: cos(angle) * rInner, y: sin(angle) * rInner))
                teeth.addLine(to: CGPoint(x: cos(aR) * rOuter, y: sin(aR) * rOuter))
            }
            let teethNode = SKShapeNode(path: teeth)
            teethNode.strokeColor = color
            teethNode.lineWidth = 1.6
            terrainIconNode.addChild(teethNode)

        case .pit:
            // Tepi lubang gelap bergradasi dalam
            let outerRim = SKShapeNode(rectOf: CGSize(width: s * 0.78, height: s * 0.78), cornerRadius: 6)
            outerRim.fillColor = UIColor(hex: 0x160D10)
            outerRim.strokeColor = ColorPalette.danger.withAlphaComponent(0.35)
            outerRim.lineWidth = 1.2
            terrainIconNode.addChild(outerRim)

            let midRim = SKShapeNode(rectOf: CGSize(width: s * 0.58, height: s * 0.58), cornerRadius: 5)
            midRim.fillColor = UIColor(hex: 0x0B0608)
            midRim.strokeColor = ColorPalette.danger.withAlphaComponent(0.20)
            midRim.lineWidth = 1.0
            terrainIconNode.addChild(midRim)

            let core = SKShapeNode(rectOf: CGSize(width: s * 0.36, height: s * 0.36), cornerRadius: 4)
            core.fillColor = ColorPalette.pit
            core.strokeColor = .clear
            terrainIconNode.addChild(core)

        case .fire:
            if let tex = IconFactory.symbolTexture(systemName: "flame.fill", pointSize: s * 0.38, weight: .bold, color: ColorPalette.warning) {
                let sprite = SKSpriteNode(texture: tex)
                terrainIconNode.addChild(sprite)
            }

        case .exit:
            if let tex = IconFactory.symbolTexture(systemName: "arrow.up.right.square.fill", pointSize: s * 0.34, weight: .bold, color: ColorPalette.safe) {
                let sprite = SKSpriteNode(texture: tex)
                terrainIconNode.addChild(sprite)
            }

        case .open:
            break
        }
    }

    func setHighlight(_ state: TileHighlightState) {
        overlayNode.removeAction(forKey: "pulse")
        overlayNode.alpha = 1.0

        switch state {
        case .none:
            overlayNode.fillColor = .clear
            overlayNode.strokeColor = .clear
            overlayNode.lineWidth = 1.5
        case .moveReachable:
            overlayNode.fillColor = ColorPalette.safe.withAlphaComponent(0.16)
            overlayNode.strokeColor = ColorPalette.safe.withAlphaComponent(0.80)
            overlayNode.lineWidth = 1.8
        case .attackReachable:
            overlayNode.fillColor = ColorPalette.danger.withAlphaComponent(0.16)
            overlayNode.strokeColor = ColorPalette.danger.withAlphaComponent(0.85)
            overlayNode.lineWidth = 2.0
        case .selected:
            overlayNode.fillColor = ColorPalette.commander.withAlphaComponent(0.12)
            overlayNode.strokeColor = ColorPalette.commander
            overlayNode.lineWidth = 2.6
        case .previewTarget:
            overlayNode.fillColor = ColorPalette.commander.withAlphaComponent(0.24)
            overlayNode.strokeColor = ColorPalette.commander
            overlayNode.lineWidth = 3.0
        case .previewCollision:
            overlayNode.fillColor = ColorPalette.warning.withAlphaComponent(0.30)
            overlayNode.strokeColor = ColorPalette.warning
            overlayNode.lineWidth = 2.6
        case .onboardingPulse:
            overlayNode.fillColor = ColorPalette.commander.withAlphaComponent(0.10)
            overlayNode.strokeColor = ColorPalette.commander
            overlayNode.lineWidth = 2.8
            let pulse = SKAction.repeatForever(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.35, duration: 0.65),
                SKAction.fadeAlpha(to: 1.0, duration: 0.65)
            ]))
            overlayNode.run(pulse, withKey: "pulse")
        }
    }

    /// Menampilkan ikon target merah ramping untuk ancaman jarak dekat (tanpa blok arsir tebal).
    func setMeleeTargetReticle(_ visible: Bool) {
        dangerOverlay.removeAllChildren()
        dangerOverlay.isHidden = !visible
        guard visible else { return }

        let s = tileSize
        let tint = SKShapeNode(rectOf: CGSize(width: s - 6, height: s - 6), cornerRadius: 4)
        tint.fillColor = ColorPalette.danger.withAlphaComponent(0.12)
        tint.strokeColor = ColorPalette.danger.withAlphaComponent(0.65)
        tint.lineWidth = 1.4
        dangerOverlay.addChild(tint)

        if let tex = IconFactory.symbolTexture(systemName: "scope", pointSize: s * 0.34, weight: .semibold, color: ColorPalette.danger.withAlphaComponent(0.85)) {
            let reticle = SKSpriteNode(texture: tex)
            dangerOverlay.addChild(reticle)
        }
    }

    /// Menampilkan penanda titik jatuh tipis untuk proyektil melambung `absolute_tile`.
    func setLobbedTargetMarker(_ visible: Bool) {
        dangerOverlay.removeAllChildren()
        dangerOverlay.isHidden = !visible
        guard visible else { return }

        let s = tileSize
        let circle = SKShapeNode(circleOfRadius: s * 0.28)
        circle.fillColor = ColorPalette.danger.withAlphaComponent(0.14)
        circle.strokeColor = ColorPalette.danger.withAlphaComponent(0.85)
        circle.lineWidth = 1.8
        dangerOverlay.addChild(circle)

        let dot = SKShapeNode(circleOfRadius: 3.5)
        dot.fillColor = ColorPalette.danger
        dot.strokeColor = .clear
        dangerOverlay.addChild(dot)
    }
}
