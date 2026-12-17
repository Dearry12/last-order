import SpriteKit
import UIKit

/// Info aktor ringkas untuk kartu mengambang di tepi layar (tidak menutupi target).
struct ActorInfoCardData: Sendable {
    let title: String
    let subtitle: String
    let statsLine: String
    let abilityLine: String
    let isEnemy: Bool
    let showOnLeadingSide: Bool
}

/// Ringkasan state UI yang dikirim dari GameScene ke HUD di GameViewController.
struct TacticalHUDState: Sendable {
    let waveNumber: Int
    let turnNumber: Int
    let turnPhase: TurnPhase
    let gateHp: Int
    let gateMaxHp: Int
    let coins: Int
    let commanderChargesRemaining: Int
    let canUndoMove: Bool
    let hasPreview: Bool
    let activeCommanderOrder: CommanderOrderType?
    let previewText: String
    let onboardingBannerText: String?
    let infoCard: ActorInfoCardData?
}

protocol GameSceneHUDDelegate: AnyObject {
    func gameScene(_ scene: GameScene, didUpdateHUD state: TacticalHUDState)
}

/// Papan grid taktis SpriteKit (fleksibel `cols × rows`, bawaan MVP 10×6 Pertahanan Benteng).
/// Dibuat programatis tanpa bergantung pada berkas `.sks`.
final class GameScene: SKScene {
    weak var hudDelegate: GameSceneHUDDelegate?
    var onWaveCompleted: ((WaveRewardSummary, EventCardInstance?) -> Void)?
    var onOpenPreparationRequested: (() -> Void)?

    private(set) var snapshot: AutoSaveSnapshot
    private var rng: DeterministicRNG
    private let autoSaveManager = AutoSaveManager()

    private var waveGateTookDamage = false
    private var waveUnitDied = false
    private var waveDefeatedElite = false

    private let boardRoot = SKNode()
    private let intentOverlay = SKNode()
    private let previewOverlay = SKNode()
    private let fxOverlay = SKNode()

    private var tileNodes: [GridCoord: TileNode] = [:]
    private var actorNodes: [String: ActorNode] = [:]

    private var boardArea: CGRect = .zero
    private var tileSize: CGFloat = 46.0
    private var boardOrigin: CGPoint = .zero

    private var selectedUnitId: String?
    private var inspectedEnemyId: String?
    private var reachableMoveCoords: Set<GridCoord> = []
    private var attackableEnemyIds: Set<String> = []
    private var pendingCommanderOrder: CommanderOrderType?
    private var onboardingCompleted = false
    private var isAnimating = false

    private let lightHaptic = UIImpactFeedbackGenerator(style: .light)
    private let heavyHaptic = UIImpactFeedbackGenerator(style: .heavy)

    init(size: CGSize, initialSnapshot: AutoSaveSnapshot? = nil) {
        let snap = initialSnapshot ?? Self.buildInitialWave1Snapshot()
        self.snapshot = snap
        self.rng = DeterministicRNG(state: snap.rngState)
        super.init(size: size)
        self.backgroundColor = ColorPalette.background
        self.scaleMode = .resizeFill
    }

    required init?(coder aDecoder: NSCoder) {
        let snap = Self.buildInitialWave1Snapshot()
        self.snapshot = snap
        self.rng = DeterministicRNG(state: snap.rngState)
        super.init(coder: aDecoder)
        self.backgroundColor = ColorPalette.background
    }

    override func didMove(to view: SKView) {
        super.didMove(to: view)
        lightHaptic.prepare()
        heavyHaptic.prepare()

        if boardRoot.parent == nil {
            addChild(boardRoot)
            intentOverlay.zPosition = 4.2
            previewOverlay.zPosition = 8
            fxOverlay.zPosition = 12
            boardRoot.addChild(intentOverlay)
            boardRoot.addChild(previewOverlay)
            boardRoot.addChild(fxOverlay)
        }
        rebuildScene()
    }

    func updateBoardArea(_ rectInScene: CGRect) {
        boardArea = rectInScene
        if boardRoot.parent != nil {
            rebuildScene()
        }
    }

    // MARK: - Skenario Gelombang 1 Nyata (WaveCatalog)

    static func buildInitialWave1Snapshot() -> AutoSaveSnapshot {
        var grid = WaveCatalog.makeGrid(gridId: "fortress_gate_01", mode: .fortressDefense, cols: 10, rows: 6)

        let starterConfigs: [(id: String, name: String, classId: UnitClassId, stars: Int, pos: GridCoord)] = [
            ("unit_01", "Sera", .shieldGuard, 2, GridCoord(x: 4, y: 2)),
            ("unit_02", "Raka", .lineLancer, 1, GridCoord(x: 3, y: 2)),
            ("unit_03", "Kira", .sharpshooter, 2, GridCoord(x: 2, y: 1)),
            ("unit_04", "Vero", .shadowScout, 1, GridCoord(x: 4, y: 4))
        ]

        var roster: [Unit] = []
        for cfg in starterConfigs {
            let tmpl = UnitCatalog.template(for: cfg.classId)
            let unit = Unit(
                unitId: cfg.id,
                name: cfg.name,
                classId: cfg.classId,
                stars: cfg.stars,
                state: .active,
                position: cfg.pos,
                facing: .east,
                stats: tmpl.makeBaseStats(stars: cfg.stars),
                growth: UnitGrowth(toughnessMax: GameConstants.Toughness.maxSlots(forStars: cfg.stars)),
                traits: UnitTraits(positive: .calmUnderPressure, flaw: .reckless),
                bonds: [],
                equipment: UnitEquipmentSlots(weaponOrToolId: nil, armorOrCharmId: nil),
                status: UnitStatus(canSplitMove: tmpl.canSplitMove),
                serviceRecord: ServiceRecord()
            )
            grid.setOccupant(unit.unitId, at: unit.position)
            roster.append(unit)
        }

        let enemies = WaveCatalog.spawnEnemies(forWave: 1)
        for enemy in enemies {
            grid.setOccupant(enemy.enemyId, at: enemy.position)
        }

        var snap = AutoSaveSnapshot(
            schemaVersion: GameConstants.schemaVersion,
            saveId: "run_001_slot_auto",
            savedAt: "",
            commitSequence: 1,
            checksum: "",
            rngState: RNGState(seed: 20261217, stepCount: 0),
            appContext: AppContext(
                activeScreen: .tacticalBattle,
                battleMode: .fortressDefense,
                turnPhase: .playerTurn,
                turnNumber: 1,
                waveOrFloor: 1,
                runNumber: 1,
                runStatus: .inProgress
            ),
            fortressState: FortressState(
                gateHp: 10,
                gateMaxHp: 10,
                resources: Resources(coins: 50, iron: 2, fiber: 1, towerCore: 0),
                facilities: .initial,
                pityCounters: .initial(),
                commanderCharges: .standard
            ),
            undoBuffer: .empty,
            activeBattle: ActiveBattleState(
                gridRef: grid.gridId,
                selectedUnitId: nil,
                grid: grid,
                enemies: enemies,
                lockedIntents: [],
                pendingPreviewTarget: nil
            ),
            expeditionSatchel: .inactive,
            roster: roster,
            equipment: [],
            memorialArchive: [],
            pendingEventCard: nil,
            deviceSettings: .default
        )

        TurnStateMachine.generateEnemyIntents(snapshot: &snap)
        return snap
    }

    // MARK: - Tata Letak & Render Papan

    func rebuildScene() {
        guard let battle = snapshot.activeBattle else { return }
        let grid = battle.grid

        let available = boardArea == .zero
            ? CGRect(x: 24, y: 54, width: max(100, size.width - 48), height: max(100, size.height - 96))
            : boardArea

        let maxTileW = available.width / CGFloat(grid.cols)
        let maxTileH = available.height / CGFloat(grid.rows)
        tileSize = floor(min(maxTileW, maxTileH))

        let totalW = tileSize * CGFloat(grid.cols)
        let totalH = tileSize * CGFloat(grid.rows)
        let originX = available.midX - totalW / 2
        let originY = available.midY + totalH / 2
        boardOrigin = CGPoint(x: originX, y: originY)

        for node in tileNodes.values { node.removeFromParent() }
        for node in actorNodes.values { node.removeFromParent() }
        tileNodes.removeAll()
        actorNodes.removeAll()

        let highContrast = snapshot.deviceSettings.highContrastBorders

        for tile in grid.tiles {
            let node = TileNode(tile: tile, size: tileSize, highContrast: highContrast)
            node.position = pointForCoord(tile.coord)
            node.zPosition = 1
            boardRoot.addChild(node)
            tileNodes[tile.coord] = node
        }

        for unit in snapshot.roster where unit.state == .active {
            let eff = CombatEngine.effectiveStats(for: unit, on: grid, roster: snapshot.roster, equipment: snapshot.equipment)
            let node = ActorNode(actorId: unit.unitId, isEnemy: false, size: tileSize)
            node.position = pointForCoord(unit.position)
            node.zPosition = 5
            node.update(unit: unit, effectiveMaxHp: eff.maxHp)
            boardRoot.addChild(node)
            actorNodes[unit.unitId] = node
        }

        for enemy in battle.enemies where enemy.isAlive {
            let node = ActorNode(actorId: enemy.enemyId, isEnemy: true, size: tileSize)
            node.position = pointForCoord(enemy.position)
            node.zPosition = 5
            node.update(enemy: enemy)
            boardRoot.addChild(node)
            actorNodes[enemy.enemyId] = node
        }

        refreshVisualOverlays()
        notifyHUD()
    }

    private func pointForCoord(_ coord: GridCoord) -> CGPoint {
        CGPoint(
            x: boardOrigin.x + (CGFloat(coord.x) + 0.5) * tileSize,
            y: boardOrigin.y - (CGFloat(coord.y) + 0.5) * tileSize
        )
    }

    /// Titik awal garis di **tepi luar** petak agar tidak pernah melintasi tengah token musuh/unit.
    private func edgePoint(from coord: GridCoord, toward direction: Facing, insetFactor: CGFloat = 0.44) -> CGPoint {
        let c = pointForCoord(coord)
        let d = tileSize * insetFactor
        return CGPoint(
            x: c.x + CGFloat(direction.vector.dx) * d,
            y: c.y - CGFloat(direction.vector.dy) * d
        )
    }

    private func coordForPoint(_ point: CGPoint) -> GridCoord? {
        guard let grid = snapshot.activeBattle?.grid else { return nil }
        let dx = point.x - boardOrigin.x
        let dy = boardOrigin.y - point.y
        guard dx >= 0, dy >= 0 else { return nil }
        let col = Int(floor(dx / tileSize))
        let row = Int(floor(dy / tileSize))
        let coord = GridCoord(x: col, y: row)
        return grid.isInBounds(coord) ? coord : nil
    }

    // MARK: - Refresh Sorotan, 3 Tipe Niat (Tepi Luar), Onboarding & Pratinjau

    private func refreshVisualOverlays() {
        guard let battle = snapshot.activeBattle else { return }

        for (_, node) in tileNodes {
            node.setHighlight(.none)
            node.setMeleeTargetReticle(false)
            node.setLobbedTargetMarker(false)
        }
        intentOverlay.removeAllChildren()
        previewOverlay.removeAllChildren()

        // 1. Render 3 tipe niat terkunci musuh (garis selalu mulai dari tepi luar token!)
        for intent in battle.lockedIntents where !intent.cancelled {
            let currentEnemy = battle.enemies.first(where: { $0.enemyId == intent.enemyId && $0.isAlive })
            let impact = EnemyAISystem.resolveAffectedTiles(intent: intent, currentEnemy: currentEnemy, grid: battle.grid, roster: snapshot.roster)
            guard !impact.cancelled else { continue }

            switch intent.lockType {
            case .fixedLine:
                // Sinar putus-putus transparan ramping dari tepi luar `originSnapshot` (tetap terbaca saat musuh terdorong!)
                if let dir = intent.lineDirection {
                    let facing = intent.facing
                    let startEdge = edgePoint(from: intent.originSnapshot, toward: facing, insetFactor: 0.45)
                    let endCoord = impact.affectedTiles.last ?? intent.originSnapshot.offset(dx: dir.dx * dir.maxSteps, dy: dir.dy * dir.maxSteps)
                    let endPt = pointForCoord(endCoord)
                    drawBeam(from: startEdge, to: endPt, color: ColorPalette.danger.withAlphaComponent(0.75), width: 2.0, dashed: true)

                    // Titik jangkar kecil di tepi `originSnapshot`
                    let anchor = SKShapeNode(circleOfRadius: 3.5)
                    anchor.fillColor = ColorPalette.danger
                    anchor.strokeColor = ColorPalette.textPrimary
                    anchor.lineWidth = 1.0
                    anchor.position = startEdge
                    intentOverlay.addChild(anchor)

                    // Ikon target tipis hanya pada petak ujung
                    tileNodes[endCoord]?.setMeleeTargetReticle(true)
                }

            case .relativeArea:
                if let enemy = currentEnemy {
                    for c in impact.affectedTiles {
                        tileNodes[c]?.setMeleeTargetReticle(true)
                        let dir = Facing.from(origin: enemy.position, to: c, fallback: intent.facing)
                        let startEdge = edgePoint(from: enemy.position, toward: dir, insetFactor: 0.45)
                        let endEdge = edgePoint(from: c, toward: dir.opposite, insetFactor: 0.30)
                        drawBeam(from: startEdge, to: endEdge, color: ColorPalette.danger.withAlphaComponent(0.85), width: 2.0, dashed: false)
                    }
                }

            case .absoluteTile:
                if currentEnemy != nil {
                    for c in impact.affectedTiles {
                        tileNodes[c]?.setLobbedTargetMarker(true)
                    }
                }
            }
        }

        // 2. Panduan lembut Gelombang 1 Putaran 1: sorot pelan Sera (unit_01) sebelum aksi pertama
        let showOnboarding = !onboardingCompleted &&
            snapshot.appContext.waveOrFloor == 1 &&
            snapshot.appContext.turnNumber == 1 &&
            selectedUnitId == nil &&
            pendingCommanderOrder == nil
        if showOnboarding, let sera = snapshot.roster.first(where: { $0.unitId == "unit_01" && $0.isActiveInBattle }) {
            tileNodes[sera.position]?.setHighlight(.onboardingPulse)
        }

        // 3. Sorotan gerak & serang unit terpilih
        if let selId = selectedUnitId, let unit = snapshot.roster.first(where: { $0.unitId == selId }) {
            tileNodes[unit.position]?.setHighlight(.selected)
        }
        for c in reachableMoveCoords {
            tileNodes[c]?.setHighlight(.moveReachable)
        }
        for enemyId in attackableEnemyIds {
            if let enemy = battle.enemies.first(where: { $0.enemyId == enemyId && $0.isAlive }) {
                tileNodes[enemy.position]?.setHighlight(.attackReachable)
            }
        }

        // 4. Pratinjau serangan kaya (panah dorong kuning, badge bonus posisi, +BENTURAN!, tengkorak)
        var lethalEnemyId: String?
        if let preview = battle.pendingPreviewTarget,
           preview.kind == .attack,
           let targetId = preview.targetId,
           let enemy = battle.enemies.first(where: { $0.enemyId == targetId }),
           let attacker = snapshot.roster.first(where: { $0.unitId == preview.actorId }) {

            tileNodes[preview.targetCoord]?.setHighlight(.previewTarget)

            let pushDir = Facing.from(origin: attacker.position, to: enemy.position, fallback: .east)
            let pushRes = (attacker.classId == .shieldGuard || attacker.classId == .lineLancer)
                ? CombatEngine.resolvePush(
                    targetPos: enemy.position,
                    direction: RelativeOffset(dx: pushDir.vector.dx, dy: pushDir.vector.dy),
                    isGiant: enemy.isGiant,
                    immuneFrontPush: enemy.properties.immuneFrontPush,
                    markedOrShaken: enemy.properties.markedByCommander || enemy.properties.shakenTurnsLeft > 0,
                    on: battle.grid
                )
                : PushResolutionResult(movedTo: nil, collided: false, collisionDamage: 0, fellIntoPit: false, hitRubbleAt: nil, hitOtherActorId: nil, secondaryCollisionDamage: 0, triggeredTrapAt: nil)

            let calc = CombatEngine.previewUnitAttack(
                attacker: attacker,
                target: enemy,
                on: battle.grid,
                roster: snapshot.roster,
                equipment: snapshot.equipment,
                collisionDamageBase: pushRes.collisionDamage
            )

            if calc.totalDamage >= enemy.stats.hp || pushRes.fellIntoPit {
                lethalEnemyId = enemy.enemyId
            }

            // Garis serang dari tepi unit ke tepi musuh
            let startPt = edgePoint(from: attacker.position, toward: pushDir, insetFactor: 0.44)
            let endPt = edgePoint(from: enemy.position, toward: pushDir.opposite, insetFactor: 0.44)
            drawArrow(from: startPt, to: endPt, color: ColorPalette.danger, width: 3.0)

            // Panah dorong kuning ke petak pantul
            if attacker.classId == .shieldGuard || attacker.classId == .lineLancer {
                let behind = enemy.position.offset(dx: pushDir.vector.dx, dy: pushDir.vector.dy)
                if battle.grid.isInBounds(behind) {
                    drawArrow(
                        from: edgePoint(from: enemy.position, toward: pushDir, insetFactor: 0.44),
                        to: pointForCoord(behind),
                        color: ColorPalette.commander,
                        width: 2.8
                    )
                    if pushRes.collided || pushRes.fellIntoPit {
                        tileNodes[behind]?.setHighlight(.previewCollision)
                    }
                }
            }

            // Badge melayang: kerusakan akhir + posisi + benturan
            let enemyPt = pointForCoord(enemy.position)
            var tags: [String] = ["-\(calc.totalDamage)"]
            switch calc.positionRelation {
            case .side: tags.append("+15% SAMPING")
            case .back: tags.append("+30% BELAKANG")
            case .front: break
            }
            if pushRes.fellIntoPit {
                tags.append("JATUH!")
            } else if calc.collisionDamage > 0 {
                tags.append("+BENTURAN!")
            }
            drawPreviewPill(text: tags.joined(separator: " • "), at: CGPoint(x: enemyPt.x, y: enemyPt.y + tileSize * 0.62))
        } else if let preview = battle.pendingPreviewTarget, preview.kind == .commanderOrder {
            tileNodes[preview.targetCoord]?.setHighlight(.previewTarget)
        }

        for unit in snapshot.roster where unit.state == .active {
            let eff = CombatEngine.effectiveStats(for: unit, on: battle.grid, roster: snapshot.roster, equipment: snapshot.equipment)
            if !isAnimating {
                actorNodes[unit.unitId]?.position = pointForCoord(unit.position)
            }
            actorNodes[unit.unitId]?.update(unit: unit, effectiveMaxHp: eff.maxHp)
        }
        for enemy in battle.enemies where enemy.isAlive {
            if !isAnimating {
                actorNodes[enemy.enemyId]?.position = pointForCoord(enemy.position)
            }
            actorNodes[enemy.enemyId]?.update(enemy: enemy, previewLethal: enemy.enemyId == lethalEnemyId)
        }
    }

    private func drawBeam(from start: CGPoint, to end: CGPoint, color: UIColor, width: CGFloat, dashed: Bool) {
        let path = CGMutablePath()
        path.move(to: start)
        path.addLine(to: end)
        let shape = dashed
            ? SKShapeNode(path: path.copy(dashingWithPhase: 0, lengths: [6, 5]))
            : SKShapeNode(path: path)
        shape.strokeColor = color
        shape.lineWidth = width
        shape.lineCap = .round
        intentOverlay.addChild(shape)
    }

    private func drawArrow(from start: CGPoint, to end: CGPoint, color: UIColor, width: CGFloat) {
        let path = CGMutablePath()
        path.move(to: start)
        path.addLine(to: end)
        let line = SKShapeNode(path: path)
        line.strokeColor = color
        line.lineWidth = width
        line.lineCap = .round
        previewOverlay.addChild(line)

        let angle = atan2(end.y - start.y, end.x - start.x)
        let headLen: CGFloat = 9
        let head = CGMutablePath()
        head.move(to: end)
        head.addLine(to: CGPoint(x: end.x - headLen * cos(angle - .pi / 6), y: end.y - headLen * sin(angle - .pi / 6)))
        head.addLine(to: CGPoint(x: end.x - headLen * cos(angle + .pi / 6), y: end.y - headLen * sin(angle + .pi / 6)))
        head.closeSubpath()
        let headNode = SKShapeNode(path: head)
        headNode.fillColor = color
        headNode.strokeColor = .clear
        previewOverlay.addChild(headNode)
    }

    private func drawPreviewPill(text: String, at point: CGPoint) {
        let label = SKLabelNode(fontNamed: "Menlo-Bold")
        label.text = text
        label.fontSize = 10.5
        label.fontColor = ColorPalette.textPrimary
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center

        let padX: CGFloat = 8
        let bg = SKShapeNode(rectOf: CGSize(width: label.frame.width + padX * 2, height: 20), cornerRadius: 5)
        bg.fillColor = ColorPalette.background.withAlphaComponent(0.95)
        bg.strokeColor = ColorPalette.commander
        bg.lineWidth = 1.4
        bg.position = point
        bg.addChild(label)
        previewOverlay.addChild(bg)
    }

    // MARK: - Kontrol Sentuh (Gerak Langsung + Konfirmasi Khusus Serang/Perintah)

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isAnimating, let touch = touches.first else { return }
        let loc = touch.location(in: self)
        guard let coord = coordForPoint(loc) else { return }
        handleTileTap(at: coord)
    }

    private func handleTileTap(at coord: GridCoord) {
        guard var battle = snapshot.activeBattle else { return }

        // 1. Mode Perintah Komandan: pratinjau + wajib Konfirmasi
        if let order = pendingCommanderOrder {
            if order == .markPriority, let enemy = battle.enemies.first(where: { $0.position == coord && $0.isAlive }) {
                inspectedEnemyId = enemy.enemyId
                battle.pendingPreviewTarget = PendingPreviewTarget(
                    kind: .commanderOrder, actorId: "commander", targetCoord: coord,
                    targetId: enemy.enemyId, commanderOrderType: .markPriority,
                    swapPartnerId: nil, previewDamage: nil, previewCollisionDamage: nil
                )
                snapshot.activeBattle = battle
                lightHaptic.impactOccurred()
                refreshVisualOverlays()
                notifyHUD()
                return
            }
            if order == .emergencyShield, let unit = snapshot.roster.first(where: { $0.position == coord && $0.state == .active }) {
                battle.pendingPreviewTarget = PendingPreviewTarget(
                    kind: .commanderOrder, actorId: "commander", targetCoord: coord,
                    targetId: unit.unitId, commanderOrderType: .emergencyShield,
                    swapPartnerId: nil, previewDamage: nil, previewCollisionDamage: nil
                )
                snapshot.activeBattle = battle
                lightHaptic.impactOccurred()
                refreshVisualOverlays()
                notifyHUD()
                return
            }
        }

        // 2. Ketuk unit aktif untuk memilih & melihat kartu info
        if let tappedUnit = snapshot.roster.first(where: { $0.state == .active && $0.position == coord }) {
            lightHaptic.impactOccurred()
            inspectedEnemyId = nil
            selectUnit(tappedUnit.unitId)
            return
        }

        // 3. Ketuk musuh dalam jangkauan -> PRATINJAU serangan (wajib Konfirmasi)
        if let selId = selectedUnitId,
           let unit = snapshot.roster.first(where: { $0.unitId == selId && $0.isActiveInBattle }),
           !unit.status.hasActed,
           let enemy = battle.enemies.first(where: { $0.position == coord && $0.isAlive }),
           attackableEnemyIds.contains(enemy.enemyId) {

            inspectedEnemyId = enemy.enemyId
            let pushBase = (unit.classId == .shieldGuard || unit.classId == .lineLancer)
            let pushDir = Facing.from(origin: unit.position, to: enemy.position, fallback: .east)
            let pushRes = pushBase
                ? CombatEngine.resolvePush(
                    targetPos: enemy.position,
                    direction: RelativeOffset(dx: pushDir.vector.dx, dy: pushDir.vector.dy),
                    isGiant: enemy.isGiant,
                    immuneFrontPush: enemy.properties.immuneFrontPush,
                    markedOrShaken: enemy.properties.markedByCommander || enemy.properties.shakenTurnsLeft > 0,
                    on: battle.grid
                )
                : PushResolutionResult(movedTo: nil, collided: false, collisionDamage: 0, fellIntoPit: false, hitRubbleAt: nil, hitOtherActorId: nil, secondaryCollisionDamage: 0, triggeredTrapAt: nil)

            let calc = CombatEngine.previewUnitAttack(
                attacker: unit,
                target: enemy,
                on: battle.grid,
                roster: snapshot.roster,
                equipment: snapshot.equipment,
                collisionDamageBase: pushRes.collisionDamage
            )

            battle.pendingPreviewTarget = PendingPreviewTarget(
                kind: .attack,
                actorId: unit.unitId,
                targetCoord: coord,
                targetId: enemy.enemyId,
                commanderOrderType: nil,
                swapPartnerId: nil,
                previewDamage: calc.totalDamage,
                previewCollisionDamage: calc.collisionDamage
            )
            snapshot.activeBattle = battle
            lightHaptic.impactOccurred()
            refreshVisualOverlays()
            notifyHUD()
            return
        }

        // 4. Ketuk musuh di luar jangkauan -> hanya tampilkan kartu info musuh
        if let enemy = battle.enemies.first(where: { $0.position == coord && $0.isAlive }) {
            inspectedEnemyId = enemy.enemyId
            lightHaptic.impactOccurred()
            refreshVisualOverlays()
            notifyHUD()
            return
        }

        // 5. Ketuk petak hijau yang terjangkau -> LANGSUNG GERAK (tanpa Konfirmasi; Batalkan Gerak tetap aktif!)
        if let selId = selectedUnitId, reachableMoveCoords.contains(coord) {
            performImmediateMove(unitId: selId, to: coord)
        }
    }

    private func performImmediateMove(unitId: String, to destination: GridCoord) {
        let oldNode = actorNodes[unitId]
        do {
            _ = try TurnStateMachine.moveUnit(unitId: unitId, to: destination, snapshot: &snapshot)
            onboardingCompleted = true
            lightHaptic.impactOccurred()

            let destPt = pointForCoord(destination)
            if let node = oldNode {
                isAnimating = true
                let slide = SKAction.move(to: destPt, duration: 0.16)
                slide.timingMode = .easeOut
                node.run(slide) { [weak self] in
                    guard let self else { return }
                    self.isAnimating = false
                    self.selectUnit(unitId)
                }
            } else {
                selectUnit(unitId)
            }
            _ = try? autoSaveManager.saveSnapshot(snapshot)
        } catch {
            snapshot.activeBattle?.pendingPreviewTarget = nil
        }
    }

    private func selectUnit(_ unitId: String) {
        guard let battle = snapshot.activeBattle,
              let unit = snapshot.roster.first(where: { $0.unitId == unitId && $0.isActiveInBattle }) else {
            return
        }
        pendingCommanderOrder = nil
        selectedUnitId = unitId
        snapshot.activeBattle?.pendingPreviewTarget = nil

        let eff = CombatEngine.effectiveStats(for: unit, on: battle.grid, roster: snapshot.roster, equipment: snapshot.equipment)

        reachableMoveCoords.removeAll()
        if !unit.status.hasMoved {
            var visited: [GridCoord: Int] = [unit.position: 0]
            var queue: [(GridCoord, Int)] = [(unit.position, 0)]
            while !queue.isEmpty {
                let (cur, cost) = queue.removeFirst()
                for dir in Facing.allCases {
                    let next = cur.offset(dx: dir.vector.dx, dy: dir.vector.dy)
                    guard let tile = battle.grid.tile(at: next), tile.passable, tile.occupantId == nil else { continue }
                    let stepCost = tile.terrain == .wall ? (eff.wallCostOverride ?? 2) : tile.moveCost
                    let newCost = cost + stepCost
                    if newCost <= eff.moveRange, (visited[next] ?? Int.max) > newCost {
                        visited[next] = newCost
                        queue.append((next, newCost))
                        reachableMoveCoords.insert(next)
                    }
                }
            }
        }

        attackableEnemyIds.removeAll()
        if !unit.status.hasActed {
            for enemy in battle.enemies where enemy.isAlive {
                let dist = unit.position.manhattanDistance(to: enemy.position)
                if dist >= eff.attackRangeMin && dist <= eff.attackRangeMax {
                    if unit.classId == .sharpshooter {
                        if CombatEngine.hasClearLineOfSight(from: unit.position, to: enemy.position, on: battle.grid) {
                            attackableEnemyIds.insert(enemy.enemyId)
                        }
                    } else {
                        attackableEnemyIds.insert(enemy.enemyId)
                    }
                }
            }
        }

        refreshVisualOverlays()
        notifyHUD()
    }

    // MARK: - Aksi Eksplisit dari HUD + Animasi Juice

    func toggleCommanderOrder(_ order: CommanderOrderType) {
        guard snapshot.fortressState.commanderCharges.remaining > 0 else { return }
        lightHaptic.impactOccurred()
        if pendingCommanderOrder == order {
            pendingCommanderOrder = nil
        } else {
            pendingCommanderOrder = order
            selectedUnitId = nil
            reachableMoveCoords.removeAll()
            attackableEnemyIds.removeAll()
        }
        snapshot.activeBattle?.pendingPreviewTarget = nil
        refreshVisualOverlays()
        notifyHUD()
    }

    func confirmPendingAction() {
        guard !isAnimating, let preview = snapshot.activeBattle?.pendingPreviewTarget else { return }

        switch preview.kind {
        case .attack:
            guard var battle = snapshot.activeBattle,
                  let uIdx = snapshot.roster.firstIndex(where: { $0.unitId == preview.actorId }),
                  let targetId = preview.targetId,
                  let eIdx = battle.enemies.firstIndex(where: { $0.enemyId == targetId && $0.isAlive }) else {
                return
            }

            onboardingCompleted = true
            let attacker = snapshot.roster[uIdx]
            let enemy = battle.enemies[eIdx]
            let pushDir = Facing.from(origin: attacker.position, to: enemy.position, fallback: .east)
            let pushVec = RelativeOffset(dx: pushDir.vector.dx, dy: pushDir.vector.dy)

            let pushes = (attacker.classId == .shieldGuard || attacker.classId == .lineLancer)
            let pushRes = pushes
                ? CombatEngine.resolvePush(
                    targetPos: enemy.position,
                    direction: pushVec,
                    isGiant: enemy.isGiant,
                    immuneFrontPush: enemy.properties.immuneFrontPush,
                    markedOrShaken: enemy.properties.markedByCommander || enemy.properties.shakenTurnsLeft > 0,
                    on: battle.grid
                )
                : PushResolutionResult(movedTo: nil, collided: false, collisionDamage: 0, fellIntoPit: false, hitRubbleAt: nil, hitOtherActorId: nil, secondaryCollisionDamage: 0, triggeredTrapAt: nil)

            let dmgResult = CombatEngine.previewUnitAttack(
                attacker: attacker,
                target: enemy,
                on: battle.grid,
                roster: snapshot.roster,
                equipment: snapshot.equipment,
                collisionDamageBase: pushRes.collisionDamage
            )

            // Simpan posisi animasi sebelum update state
            let attackerOriginPt = pointForCoord(attacker.position)
            let enemyOriginPt = pointForCoord(enemy.position)
            let enemyNode = actorNodes[enemy.enemyId]
            let attackerNode = actorNodes[attacker.unitId]

            // Terapkan state tempur
            snapshot.roster[uIdx].facing = pushDir
            snapshot.roster[uIdx].status.hasActed = true
            battle.enemies[eIdx].stats.hp = max(0, battle.enemies[eIdx].stats.hp - dmgResult.totalDamage)

            if pushRes.fellIntoPit {
                battle.grid.clearOccupant(enemy.enemyId)
                battle.enemies[eIdx].stats.hp = 0
            } else if let movedTo = pushRes.movedTo, battle.enemies[eIdx].isAlive {
                battle.grid.clearOccupant(enemy.enemyId)
                battle.enemies[eIdx].position = movedTo
                battle.grid.setOccupant(enemy.enemyId, at: movedTo)
            }

            let enemyDied = !battle.enemies[eIdx].isAlive
            if enemyDied {
                battle.grid.clearOccupant(enemy.enemyId)
                inspectedEnemyId = nil
                if battle.enemies[eIdx].tier == .elite {
                    waveDefeatedElite = true
                }
            }

            battle.pendingPreviewTarget = nil
            snapshot.activeBattle = battle
            snapshot.undoBuffer = .empty
            snapshot.undoBuffer.actionCommitted = true
            reachableMoveCoords.removeAll()
            attackableEnemyIds.removeAll()

            persistSnapshot()

            // Animasi Juice: lunge + slide + screen shake + partikel puing + angka damage melayang + haptik
            isAnimating = true
            let lungeTarget = CGPoint(
                x: attackerOriginPt.x + CGFloat(pushDir.vector.dx) * tileSize * 0.30,
                y: attackerOriginPt.y - CGFloat(pushDir.vector.dy) * tileSize * 0.30
            )

            attackerNode?.run(SKAction.sequence([
                SKAction.move(to: lungeTarget, duration: 0.08),
                SKAction.move(to: attackerOriginPt, duration: 0.12)
            ]))

            spawnFloatingText("-\(dmgResult.directDamage)", at: enemyOriginPt, color: ColorPalette.danger, size: 16)
            if dmgResult.collisionDamage > 0 {
                spawnFloatingText("BENTURAN +\(dmgResult.collisionDamage)!", at: CGPoint(x: enemyOriginPt.x, y: enemyOriginPt.y + 18), color: ColorPalette.warning, size: 12)
            }
            if pushRes.fellIntoPit {
                spawnFloatingText("JATUH!", at: CGPoint(x: enemyOriginPt.x, y: enemyOriginPt.y + 20), color: ColorPalette.danger, size: 14)
            }

            if pushRes.collided || enemyDied || pushRes.fellIntoPit {
                heavyHaptic.impactOccurred()
                triggerScreenShake(intensity: enemyDied ? 5.0 : 3.2)
            } else {
                lightHaptic.impactOccurred()
            }

            if let rubbleCoord = pushRes.hitRubbleAt {
                spawnDebrisBurst(at: pointForCoord(rubbleCoord), color: UIColor(hex: 0x6B7280))
            }

            if let movedTo = pushRes.movedTo, !enemyDied {
                let targetPt = pointForCoord(movedTo)
                enemyNode?.run(SKAction.move(to: targetPt, duration: 0.16))
            }

            if enemyDied {
                spawnDebrisBurst(at: enemyOriginPt, color: ColorPalette.danger)
                enemyNode?.run(SKAction.sequence([
                    SKAction.wait(forDuration: 0.06),
                    SKAction.group([
                        SKAction.scale(to: pushRes.fellIntoPit ? 0.2 : 1.35, duration: 0.16),
                        SKAction.fadeOut(withDuration: 0.16)
                    ]),
                    SKAction.removeFromParent()
                ]))
                actorNodes.removeValue(forKey: enemy.enemyId)
            }

            run(SKAction.wait(forDuration: 0.24)) { [weak self] in
                guard let self else { return }
                self.isAnimating = false
                self.refreshVisualOverlays()
                self.notifyHUD()
                if enemyDied {
                    self.checkWaveCompletionAfterAction()
                }
            }

        case .commanderOrder:
            if let order = preview.commanderOrderType {
                onboardingCompleted = true
                try? TurnStateMachine.executeCommanderOrder(
                    order,
                    targetUnitId: order == .emergencyShield ? preview.targetId : nil,
                    targetEnemyId: order == .markPriority ? preview.targetId : nil,
                    snapshot: &snapshot
                )
                pendingCommanderOrder = nil
                lightHaptic.impactOccurred()
                spawnFloatingText(order == .markPriority ? "DITANDAI!" : "PERISAI!", at: pointForCoord(preview.targetCoord), color: ColorPalette.commander, size: 12)
            }
            snapshot.activeBattle?.pendingPreviewTarget = nil
            persistSnapshot()
            refreshVisualOverlays()
            notifyHUD()

        case .move, .heal:
            snapshot.activeBattle?.pendingPreviewTarget = nil
            refreshVisualOverlays()
            notifyHUD()
        }
    }

    func cancelLastMove() {
        guard !isAnimating, snapshot.undoBuffer.canUndoMove, let uid = snapshot.undoBuffer.unitId else { return }
        try? TurnStateMachine.undoLastMove(snapshot: &snapshot)
        lightHaptic.impactOccurred()
        selectUnit(uid)
        persistSnapshot()
    }

    func endPlayerTurn() {
        guard !isAnimating else { return }
        onboardingCompleted = true
        selectedUnitId = nil
        inspectedEnemyId = nil
        pendingCommanderOrder = nil
        reachableMoveCoords.removeAll()
        attackableEnemyIds.removeAll()

        _ = TurnStateMachine.advancePhase(snapshot: &snapshot) // environment_resolution
        TurnStateMachine.resolveEnvironment(snapshot: &snapshot)
        _ = TurnStateMachine.advancePhase(snapshot: &snapshot) // enemy_execution
        _ = TurnStateMachine.advancePhase(snapshot: &snapshot) // wave_evaluation
        _ = TurnStateMachine.advancePhase(snapshot: &snapshot) // enemy_intent
        _ = TurnStateMachine.advancePhase(snapshot: &snapshot) // commander_order
        _ = TurnStateMachine.advancePhase(snapshot: &snapshot) // player_turn

        persistSnapshot()
        refreshVisualOverlays()
        notifyHUD()
    }

    // MARK: - Integrasi Tahap 4: Persiapan, Memorial, Kartu Kejadian & Auto-Save Atomik

    func persistSnapshot() {
        snapshot.rngState = rng.state
        _ = try? autoSaveManager.saveSnapshot(snapshot)
    }

    func saveOnBackground() {
        persistSnapshot()
    }

    func loadExistingSaveIfAny() -> AutoSaveLoadResult? {
        autoSaveManager.loadSnapshot()
    }

    func applyLoadedSnapshot(_ result: AutoSaveLoadResult) {
        snapshot = result.snapshot
        snapshot.activeBattle?.pendingPreviewTarget = nil
        rng = DeterministicRNG(state: snapshot.rngState)
        selectedUnitId = nil
        inspectedEnemyId = nil
        pendingCommanderOrder = nil
        reachableMoveCoords.removeAll()
        attackableEnemyIds.removeAll()
        if boardRoot.parent != nil {
            rebuildScene()
        } else {
            notifyHUD()
        }
    }

    func openPreparation() {
        snapshot.appContext.activeScreen = .preparationHub
        persistSnapshot()
        onOpenPreparationRequested?()
    }

    func startWave(_ waveNumber: Int) {
        let clampedWave = max(1, min(GameConstants.Combat.totalWaves, waveNumber))
        var grid = WaveCatalog.makeGrid(gridId: "fortress_gate_0\(clampedWave)", mode: .fortressDefense, cols: 10, rows: 6)

        let defaultSlots: [GridCoord] = [
            GridCoord(x: 4, y: 2),
            GridCoord(x: 3, y: 2),
            GridCoord(x: 2, y: 1),
            GridCoord(x: 4, y: 4),
            GridCoord(x: 2, y: 3),
            GridCoord(x: 3, y: 4),
            GridCoord(x: 1, y: 1),
            GridCoord(x: 1, y: 4)
        ]

        var slotIndex = 0
        for idx in snapshot.roster.indices where snapshot.roster[idx].isAlive {
            snapshot.roster[idx].state = .active
            snapshot.roster[idx].status.hasMoved = false
            snapshot.roster[idx].status.hasActed = false
            snapshot.roster[idx].facing = .east
            let pos = defaultSlots[slotIndex % defaultSlots.count]
            snapshot.roster[idx].position = pos
            grid.setOccupant(snapshot.roster[idx].unitId, at: pos)
            slotIndex += 1
        }

        let enemies = WaveCatalog.spawnEnemies(forWave: clampedWave)
        for enemy in enemies {
            grid.setOccupant(enemy.enemyId, at: enemy.position)
        }

        snapshot.appContext.activeScreen = .tacticalBattle
        snapshot.appContext.battleMode = .fortressDefense
        snapshot.appContext.turnPhase = .playerTurn
        snapshot.appContext.turnNumber = 1
        snapshot.appContext.waveOrFloor = clampedWave
        snapshot.appContext.runStatus = .inProgress
        snapshot.fortressState.commanderCharges = .standard
        snapshot.undoBuffer = .empty
        snapshot.activeBattle = ActiveBattleState(
            gridRef: grid.gridId,
            selectedUnitId: nil,
            grid: grid,
            enemies: enemies,
            lockedIntents: [],
            pendingPreviewTarget: nil
        )
        snapshot.pendingEventCard = nil

        waveGateTookDamage = false
        waveUnitDied = false
        waveDefeatedElite = false
        selectedUnitId = nil
        inspectedEnemyId = nil
        pendingCommanderOrder = nil
        reachableMoveCoords.removeAll()
        attackableEnemyIds.removeAll()

        TurnStateMachine.generateEnemyIntents(snapshot: &snapshot)
        persistSnapshot()
        rebuildScene()
    }

    func performPreparationMutation(_ block: (inout AutoSaveSnapshot, inout DeterministicRNG) throws -> Void) rethrows {
        try block(&snapshot, &rng)
        persistSnapshot()
        notifyHUD()
    }

    func forgeStarterEquipment() throws -> EquipmentItem {
        let costCoins = GameConstants.Economy.forgeStarterCostCoins
        let costIron = GameConstants.Economy.forgeStarterCostIron
        guard snapshot.fortressState.resources.coins >= costCoins,
              snapshot.fortressState.resources.iron >= costIron else {
            throw EconomyError.insufficientResources
        }
        snapshot.fortressState.resources.coins -= costCoins
        snapshot.fortressState.resources.iron -= costIron
        let template = rng.pickElement(from: EquipmentCatalog.starters)
        let itemId = "eq_\(snapshot.commitSequence)_\(snapshot.equipment.count + 1)"
        let item = template.makeItem(itemId: itemId)
        snapshot.equipment.append(item)
        snapshot.commitSequence += 1
        persistSnapshot()
        notifyHUD()
        return item
    }

    func trainUnit(unitId: String) throws {
        guard let idx = snapshot.roster.firstIndex(where: { $0.unitId == unitId && $0.isAlive }) else {
            throw EconomyError.unitNotFound
        }
        let trainLv = snapshot.fortressState.facilities.trainingGround
        let costCoins = trainLv >= 2 ? 20 : 25
        guard snapshot.fortressState.resources.coins >= costCoins else {
            throw EconomyError.insufficientResources
        }
        guard snapshot.roster[idx].growth.toughnessSpent < snapshot.roster[idx].growth.toughnessMax else {
            throw EconomyError.alreadyMaxLevel
        }
        snapshot.fortressState.resources.coins -= costCoins
        snapshot.roster[idx].growth.toughnessSpent += 1
        snapshot.roster[idx].growth.bonusAttack += 1
        snapshot.roster[idx].growth.bonusHp += 1
        snapshot.roster[idx].stats.maxHp += 1
        snapshot.roster[idx].stats.hp = min(snapshot.roster[idx].stats.maxHp, snapshot.roster[idx].stats.hp + 1)
        snapshot.roster[idx].serviceRecord.toughnessLevelsGained += 1
        snapshot.commitSequence += 1
        persistSnapshot()
        notifyHUD()
    }

    func cycleEquipment(unitId: String, slot: EquipmentSlot) {
        guard let uIdx = snapshot.roster.firstIndex(where: { $0.unitId == unitId && $0.isAlive }) else { return }
        let unit = snapshot.roster[uIdx]
        let currentItemId = slot == .weaponOrTool ? unit.equipment.weaponOrToolId : unit.equipment.armorOrCharmId

        let compatibleStorageIds = snapshot.equipment
            .filter { $0.location.type == .storage && $0.slot == slot && $0.allowedClasses.contains(unit.classId) }
            .map(\.itemId)

        if let curId = currentItemId, let oldIdx = snapshot.equipment.firstIndex(where: { $0.itemId == curId }) {
            snapshot.equipment[oldIdx].location = EquipmentLocation(type: .storage, ownerUnitId: nil, tile: nil)
        }

        if let nextId = compatibleStorageIds.first,
           let nextIdx = snapshot.equipment.firstIndex(where: { $0.itemId == nextId }) {
            snapshot.equipment[nextIdx].location = EquipmentLocation(type: .equipped, ownerUnitId: unitId, tile: nil)
            if slot == .weaponOrTool {
                snapshot.roster[uIdx].equipment.weaponOrToolId = nextId
            } else {
                snapshot.roster[uIdx].equipment.armorOrCharmId = nextId
            }
        } else {
            if slot == .weaponOrTool {
                snapshot.roster[uIdx].equipment.weaponOrToolId = nil
            } else {
                snapshot.roster[uIdx].equipment.armorOrCharmId = nil
            }
        }

        snapshot.commitSequence += 1
        persistSnapshot()
        notifyHUD()
    }

    func chooseEventCardOption(_ choice: EventChoice) {
        EventCardEngine.applyChoice(choice, snapshot: &snapshot)
        persistSnapshot()
        notifyHUD()
    }

    func checkWaveCompletionAfterAction() {
        guard let battle = snapshot.activeBattle else { return }
        let remainingAlive = battle.enemies.filter(\.isAlive).count
        guard remainingAlive == 0 else { return }

        let completedWave = snapshot.appContext.waveOrFloor
        let reward = FortressEconomySystem.waveReward(
            waveNumber: completedWave,
            gateTookDamage: waveGateTookDamage,
            noUnitDied: !waveUnitDied,
            defeatedElite: waveDefeatedElite,
            gateHpRemaining: snapshot.fortressState.gateHp
        )
        snapshot.fortressState.resources.coins += reward.totalCoins

        if completedWave < GameConstants.Combat.totalWaves {
            snapshot.appContext.waveOrFloor = completedWave + 1
            snapshot.appContext.activeScreen = .preparationHub
        } else {
            snapshot.appContext.runStatus = .victory
            snapshot.fortressState.completedRunsCount = (snapshot.fortressState.completedRunsCount ?? 0) + 1
            snapshot.appContext.activeScreen = .preparationHub
        }

        let card = EventCardEngine.pickEligibleCard(for: snapshot)
        snapshot.pendingEventCard = card
        snapshot.commitSequence += 1
        persistSnapshot()
        onWaveCompleted?(reward, card)
    }

    // MARK: - Efek Visual (Juice)

    private func spawnFloatingText(_ text: String, at point: CGPoint, color: UIColor, size: CGFloat) {
        let label = SKLabelNode(fontNamed: "Menlo-Bold")
        label.text = text
        label.fontSize = size
        label.fontColor = color
        label.position = CGPoint(x: point.x, y: point.y + 8)
        label.zPosition = 15
        fxOverlay.addChild(label)

        let rise = SKAction.moveBy(x: 0, y: 28, duration: 0.55)
        rise.timingMode = .easeOut
        let fade = SKAction.sequence([SKAction.wait(forDuration: 0.25), SKAction.fadeOut(withDuration: 0.30)])
        label.run(SKAction.sequence([SKAction.group([rise, fade]), SKAction.removeFromParent()]))
    }

    private func spawnDebrisBurst(at point: CGPoint, color: UIColor) {
        for i in 0..<8 {
            let shard = SKShapeNode(rectOf: CGSize(width: 4, height: 4), cornerRadius: 1)
            shard.fillColor = color
            shard.strokeColor = .clear
            shard.position = point
            fxOverlay.addChild(shard)

            let angle = CGFloat(i) * (.pi / 4.0) + CGFloat.random(in: -0.25...0.25)
            let dist = CGFloat.random(in: 14...28)
            let move = SKAction.moveBy(x: cos(angle) * dist, y: sin(angle) * dist, duration: 0.26)
            move.timingMode = .easeOut
            let fade = SKAction.fadeOut(withDuration: 0.26)
            shard.run(SKAction.sequence([SKAction.group([move, fade]), SKAction.removeFromParent()]))
        }
    }

    private func triggerScreenShake(intensity: CGFloat) {
        let a = SKAction.moveBy(x: intensity, y: 0, duration: 0.03)
        let b = SKAction.moveBy(x: -intensity * 2, y: intensity * 0.5, duration: 0.03)
        let c = SKAction.moveBy(x: intensity * 1.5, y: -intensity * 0.5, duration: 0.03)
        let reset = SKAction.move(to: .zero, duration: 0.03)
        boardRoot.run(SKAction.sequence([a, b, c, reset]))
    }

    // MARK: - Pembaruan HUD & Kartu Info

    private func buildInfoCard() -> ActorInfoCardData? {
        guard let battle = snapshot.activeBattle else { return nil }

        if let eId = inspectedEnemyId, let enemy = battle.enemies.first(where: { $0.enemyId == eId && $0.isAlive }) {
            let tmpl = EnemyCatalog.template(for: enemy.archetypeId)
            let showLeft = enemy.position.x >= battle.grid.cols / 2
            return ActorInfoCardData(
                title: enemy.name,
                subtitle: enemy.tier == .elite ? "Musuh Elit" : "Musuh Dasar",
                statsLine: "HP \(enemy.stats.hp)/\(enemy.stats.maxHp)  •  ATK \(enemy.stats.attack)  •  DEF \(enemy.stats.defense)",
                abilityLine: tmpl.description,
                isEnemy: true,
                showOnLeadingSide: showLeft
            )
        }

        if let uId = selectedUnitId, let unit = snapshot.roster.first(where: { $0.unitId == uId && $0.state == .active }) {
            let eff = CombatEngine.effectiveStats(for: unit, on: battle.grid, roster: snapshot.roster, equipment: snapshot.equipment)
            let tmpl = UnitCatalog.template(for: unit.classId)
            let stars = String(repeating: "★", count: unit.stars)
            let showLeft = unit.position.x >= battle.grid.cols / 2
            return ActorInfoCardData(
                title: "\(unit.name) \(stars)",
                subtitle: tmpl.displayName,
                statsLine: "HP \(unit.stats.hp)/\(eff.maxHp)  •  ATK \(eff.attack)  •  DEF \(eff.defense)",
                abilityLine: shortAbilityHint(for: unit.classId),
                isEnemy: false,
                showOnLeadingSide: showLeft
            )
        }

        return nil
    }

    private func shortAbilityHint(for classId: UnitClassId) -> String {
        switch classId {
        case .shieldGuard: return "Serang & dorong musuh 1 petak"
        case .lineLancer: return "Tusuk 1-2 petak; dorong jarak dekat"
        case .sharpshooter: return "Tembak jauh 2-4 (+1 di Tembok)"
        case .shadowScout: return "Gerak lincah; bonus serang belakang"
        case .fieldMedic: return "Pulihkan sekutu atau geser musuh"
        }
    }

    private func notifyHUD() {
        let previewText: String
        if let p = snapshot.activeBattle?.pendingPreviewTarget {
            switch p.kind {
            case .attack:
                let dmg = p.previewDamage ?? 0
                let coll = p.previewCollisionDamage ?? 0
                previewText = coll > 0
                    ? "Total \(dmg) DMG (+\(coll) Benturan) · Tekan Konfirmasi"
                    : "Total \(dmg) DMG · Tekan Konfirmasi"
            case .commanderOrder:
                previewText = "Perintah: \(p.commanderOrderType?.displayName ?? "") · Tekan Konfirmasi"
            case .move, .heal:
                previewText = "Tekan Konfirmasi untuk mengeksekusi"
            }
        } else if let order = pendingCommanderOrder {
            previewText = order == .markPriority
                ? "Ketuk musuh untuk menandai (-1 DEF & buka dorongan)"
                : "Ketuk unit untuk memberi perisai darurat"
        } else if selectedUnitId != nil {
            previewText = "Ketuk petak hijau untuk gerak langsung, atau musuh untuk bidik"
        } else {
            previewText = "Ketuk unit biru untuk memilih & melihat jangkauan"
        }

        let onboardingBanner: String?
        if !onboardingCompleted && snapshot.appContext.waveOrFloor == 1 && snapshot.appContext.turnNumber == 1 {
            onboardingBanner = "Ketuk Sera (Perisai) di tengah, lalu geser atau dorong musuh ke arah rintangan"
        } else {
            onboardingBanner = nil
        }

        let state = TacticalHUDState(
            waveNumber: snapshot.appContext.waveOrFloor,
            turnNumber: snapshot.appContext.turnNumber,
            turnPhase: snapshot.appContext.turnPhase,
            gateHp: snapshot.fortressState.gateHp,
            gateMaxHp: snapshot.fortressState.gateMaxHp,
            coins: snapshot.fortressState.resources.coins,
            commanderChargesRemaining: snapshot.fortressState.commanderCharges.remaining,
            canUndoMove: snapshot.undoBuffer.canUndoMove,
            hasPreview: snapshot.activeBattle?.pendingPreviewTarget != nil,
            activeCommanderOrder: pendingCommanderOrder,
            previewText: previewText,
            onboardingBannerText: onboardingBanner,
            infoCard: buildInfoCard()
        )
        hudDelegate?.gameScene(self, didUpdateHUD: state)
    }
}
