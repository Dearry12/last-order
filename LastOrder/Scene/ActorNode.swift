import SpriteKit
import UIKit

/// Token visual unit/musuh menggunakan ikon peran tegas (SF Symbols -> SKTexture / vektor),
/// badge bintang jelas, angka HP tabular, dan indikator nonwarna untuk status tempur.
final class ActorNode: SKNode {
    let actorId: String
    let isEnemy: Bool
    private let bodyNode: SKShapeNode
    private let facingChevron: SKShapeNode
    private let iconContainer = SKNode()
    private let hpBadge: SKShapeNode
    private let hpLabel: SKLabelNode
    private let starLabel: SKLabelNode
    private let statusIconNode = SKNode()
    private let markRing: SKShapeNode
    private var tileSize: CGFloat

    init(actorId: String, isEnemy: Bool, size: CGFloat) {
        self.actorId = actorId
        self.isEnemy = isEnemy
        self.tileSize = size

        let radius = size * 0.35
        if isEnemy {
            let diamond = CGMutablePath()
            diamond.move(to: CGPoint(x: 0, y: radius + 2))
            diamond.addLine(to: CGPoint(x: radius + 2, y: 0))
            diamond.addLine(to: CGPoint(x: 0, y: -(radius + 2)))
            diamond.addLine(to: CGPoint(x: -(radius + 2), y: 0))
            diamond.closeSubpath()
            bodyNode = SKShapeNode(path: diamond)
        } else {
            bodyNode = SKShapeNode(circleOfRadius: radius)
        }
        bodyNode.lineWidth = 2.0

        // Chevron arah hadap di tepi luar token
        let ch = CGMutablePath()
        let r = radius + 4
        ch.move(to: CGPoint(x: r + 5, y: 0))
        ch.addLine(to: CGPoint(x: r - 1.5, y: 4.5))
        ch.addLine(to: CGPoint(x: r - 1.5, y: -4.5))
        ch.closeSubpath()
        facingChevron = SKShapeNode(path: ch)
        facingChevron.strokeColor = .clear
        facingChevron.zPosition = 2

        iconContainer.zPosition = 2.5

        hpBadge = SKShapeNode(rectOf: CGSize(width: size * 0.64, height: max(12, size * 0.26)), cornerRadius: 3)
        hpBadge.fillColor = ColorPalette.background.withAlphaComponent(0.95)
        hpBadge.strokeColor = ColorPalette.panelBorderHighContrast
        hpBadge.lineWidth = 1.0
        hpBadge.position = CGPoint(x: 0, y: -size * 0.36)
        hpBadge.zPosition = 3.5

        hpLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        hpLabel.fontSize = max(9, size * 0.20)
        hpLabel.fontColor = ColorPalette.textPrimary
        hpLabel.verticalAlignmentMode = .center
        hpLabel.horizontalAlignmentMode = .center
        hpBadge.addChild(hpLabel)

        starLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        starLabel.fontSize = max(8, size * 0.17)
        starLabel.fontColor = ColorPalette.commander
        starLabel.position = CGPoint(x: 0, y: size * 0.39)
        starLabel.verticalAlignmentMode = .center
        starLabel.zPosition = 3.5

        statusIconNode.zPosition = 5.5

        markRing = SKShapeNode(circleOfRadius: radius + 7)
        markRing.fillColor = .clear
        markRing.strokeColor = ColorPalette.commander
        markRing.lineWidth = 2.0
        markRing.isHidden = true
        markRing.zPosition = 1

        super.init()

        addChild(markRing)
        addChild(bodyNode)
        addChild(facingChevron)
        addChild(iconContainer)
        addChild(hpBadge)
        addChild(starLabel)
        addChild(statusIconNode)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) tidak didukung")
    }

    func update(unit: Unit, effectiveMaxHp: Int) {
        bodyNode.fillColor = unit.status.isDowned
            ? ColorPalette.danger.withAlphaComponent(0.55)
            : UIColor(hex: 0x162A3A)
        bodyNode.strokeColor = unit.status.isDowned
            ? ColorPalette.danger
            : (unit.status.hasActed ? ColorPalette.neutral : ColorPalette.tactical)
        facingChevron.fillColor = ColorPalette.safe

        setUnitIcon(classId: unit.classId, color: unit.status.hasActed ? ColorPalette.textSecondary : ColorPalette.textPrimary)
        hpLabel.text = "\(unit.stats.hp)/\(effectiveMaxHp)"
        hpLabel.fontColor = unit.status.isDowned ? ColorPalette.danger : ColorPalette.textPrimary
        starLabel.text = String(repeating: "★", count: unit.stars)
        starLabel.fontColor = ColorPalette.commander
        markRing.isHidden = true

        applyFacing(unit.facing)
        rebuildStatusIcons(
            isDowned: unit.status.isDowned,
            isShaken: unit.status.shakenTurnsLeft > 0,
            hasShield: unit.status.shieldStacks > 0,
            showInstantSkull: false
        )
    }

    func update(enemy: Enemy, previewLethal: Bool = false) {
        bodyNode.fillColor = enemy.tier == .elite
            ? UIColor(hex: 0x3D141B)
            : UIColor(hex: 0x2B1117)
        bodyNode.strokeColor = enemy.tier == .elite ? ColorPalette.commander : ColorPalette.danger
        facingChevron.fillColor = ColorPalette.danger

        setEnemyIcon(archetype: enemy.archetypeId, color: ColorPalette.textPrimary)
        hpLabel.text = "\(enemy.stats.hp)/\(enemy.stats.maxHp)"
        hpLabel.fontColor = enemy.stats.hp <= 2 ? ColorPalette.danger : ColorPalette.textPrimary
        starLabel.text = enemy.tier == .elite ? "ELIT" : ""
        starLabel.fontColor = ColorPalette.warning
        markRing.isHidden = !enemy.properties.markedByCommander

        applyFacing(enemy.facing)
        rebuildStatusIcons(
            isDowned: false,
            isShaken: enemy.properties.shakenTurnsLeft > 0,
            hasShield: false,
            showInstantSkull: previewLethal
        )
    }

    private func setUnitIcon(classId: UnitClassId, color: UIColor) {
        iconContainer.removeAllChildren()
        let s = tileSize

        if classId == .lineLancer {
            // Tombak miring tegas
            let shaft = CGMutablePath()
            shaft.move(to: CGPoint(x: -s * 0.16, y: -s * 0.16))
            shaft.addLine(to: CGPoint(x: s * 0.15, y: s * 0.15))
            let shaftNode = SKShapeNode(path: shaft)
            shaftNode.strokeColor = color
            shaftNode.lineWidth = 2.6
            iconContainer.addChild(shaftNode)

            let head = CGMutablePath()
            head.move(to: CGPoint(x: s * 0.21, y: s * 0.21))
            head.addLine(to: CGPoint(x: s * 0.08, y: s * 0.18))
            head.addLine(to: CGPoint(x: s * 0.18, y: s * 0.08))
            head.closeSubpath()
            let headNode = SKShapeNode(path: head)
            headNode.fillColor = ColorPalette.tactical
            headNode.strokeColor = color
            headNode.lineWidth = 1.0
            iconContainer.addChild(headNode)
            return
        }

        let name = IconFactory.unitSymbolName(for: classId)
        if let tex = IconFactory.symbolTexture(systemName: name, pointSize: s * 0.36, weight: .bold, color: color) {
            let sprite = SKSpriteNode(texture: tex)
            sprite.position = CGPoint(x: 0, y: 1)
            iconContainer.addChild(sprite)
        }
    }

    private func setEnemyIcon(archetype: EnemyArchetypeId, color: UIColor) {
        iconContainer.removeAllChildren()
        let s = tileSize
        let name = IconFactory.enemySymbolName(for: archetype)
        if let tex = IconFactory.symbolTexture(systemName: name, pointSize: s * 0.33, weight: .bold, color: color) {
            let sprite = SKSpriteNode(texture: tex)
            sprite.position = CGPoint(x: 0, y: 1)
            iconContainer.addChild(sprite)
        }
    }

    private func applyFacing(_ facing: Facing) {
        switch facing {
        case .east:  facingChevron.zRotation = 0
        case .north: facingChevron.zRotation = .pi / 2
        case .west:  facingChevron.zRotation = .pi
        case .south: facingChevron.zRotation = -.pi / 2
        }
    }

    private func rebuildStatusIcons(isDowned: Bool, isShaken: Bool, hasShield: Bool, showInstantSkull: Bool) {
        statusIconNode.removeAllChildren()
        let s = tileSize

        if isDowned {
            let beat = CGMutablePath()
            beat.move(to: CGPoint(x: -10, y: 0))
            beat.addLine(to: CGPoint(x: -4, y: 0))
            beat.addLine(to: CGPoint(x: -1, y: 6))
            beat.addLine(to: CGPoint(x: 2, y: -5))
            beat.addLine(to: CGPoint(x: 5, y: 0))
            beat.addLine(to: CGPoint(x: 10, y: 0))
            let wave = SKShapeNode(path: beat)
            wave.strokeColor = ColorPalette.textPrimary
            wave.lineWidth = 1.8
            statusIconNode.addChild(wave)
        }

        if showInstantSkull {
            // Tengkorak putih besar di atas bidang merah pekat saat pratinjau mematikan
            let badge = SKShapeNode(circleOfRadius: max(11, s * 0.25))
            badge.fillColor = ColorPalette.danger
            badge.strokeColor = ColorPalette.textPrimary
            badge.lineWidth = 1.8
            badge.position = CGPoint(x: s * 0.27, y: s * 0.26)
            let skull = SKLabelNode(text: "☠")
            skull.fontSize = max(13, s * 0.30)
            skull.fontColor = ColorPalette.textPrimary
            skull.verticalAlignmentMode = .center
            skull.horizontalAlignmentMode = .center
            badge.addChild(skull)
            statusIconNode.addChild(badge)
        } else if isShaken {
            let warn = SKLabelNode(text: "!")
            warn.fontName = "Menlo-Bold"
            warn.fontSize = max(11, s * 0.26)
            warn.fontColor = ColorPalette.warning
            warn.position = CGPoint(x: -s * 0.28, y: s * 0.26)
            warn.verticalAlignmentMode = .center
            statusIconNode.addChild(warn)
        }

        if hasShield {
            if let tex = IconFactory.symbolTexture(systemName: "shield.fill", pointSize: s * 0.22, weight: .bold, color: ColorPalette.tactical) {
                let sh = SKSpriteNode(texture: tex)
                sh.position = CGPoint(x: s * 0.29, y: s * 0.25)
                statusIconNode.addChild(sh)
            }
        }
    }
}
