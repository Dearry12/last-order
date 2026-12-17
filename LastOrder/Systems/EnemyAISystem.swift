import Foundation

struct ResolvedIntentImpact: Sendable, Equatable {
    let intentId: String
    let enemyId: String
    let cancelled: Bool
    let affectedTiles: [GridCoord]
    let hitUnitIds: [String]
    let hitGate: Bool
    let gateDamage: Int
}

/// Sistem AI musuh deterministik sesuai GDD Bagian 7:
/// Hierarki prioritas 5 tingkat & 3 tipe kunci niat (`relative_area`, `fixed_line`, `absolute_tile`).
enum EnemyAISystem {

    /// Pemecah seri tetap: sisa HP terendah -> jarak terpendek -> baris paling atas (y) -> kolom paling kiri (x).
    static func pickPrimaryTarget(for enemy: Enemy, candidates: [Unit]) -> Unit? {
        guard !candidates.isEmpty else { return nil }
        return candidates.sorted { a, b in
            if a.stats.hp != b.stats.hp { return a.stats.hp < b.stats.hp }
            let da = a.position.manhattanDistance(to: enemy.position)
            let db = b.position.manhattanDistance(to: enemy.position)
            if da != db { return da < db }
            if a.position.y != b.position.y { return a.position.y < b.position.y }
            return a.position.x < b.position.x
        }.first
    }

    /// Menghasilkan niat terkunci untuk satu musuh pada Fase 1 (`enemy_intent`).
    static func lockIntent(
        for enemy: Enemy,
        intentNumber: Int,
        grid: BattleGrid,
        roster: [Unit]
    ) -> LockedIntent {
        let intentId = String(format: "intent_%02d", intentNumber)
        let aliveUnits = roster.filter { $0.state == .active }
        let downedUnits = aliveUnits.filter { $0.status.isDowned }
        let inRangeUnits = aliveUnits.filter {
            let d = $0.position.manhattanDistance(to: enemy.position)
            return d >= enemy.stats.attackRangeMin && d <= enemy.stats.attackRangeMax
        }

        // Prioritas 1: eksekusi unit sekarat / HP terendah dalam jangkauan
        let downedInRange = inRangeUnits.filter { $0.status.isDowned }
        let target: Unit?
        let priorityRule: IntentPriorityRule

        if let exec = pickPrimaryTarget(for: enemy, candidates: downedInRange) {
            target = exec
            priorityRule = .lethalOrGate
        } else if let lethal = pickPrimaryTarget(for: enemy, candidates: inRangeUnits.filter { $0.stats.hp <= max(1, enemy.stats.attack) }) {
            target = lethal
            priorityRule = .lethalOrGate
        } else if let special = pickSpecialClassTarget(for: enemy, units: aliveUnits, grid: grid) {
            target = special
            priorityRule = .classSpecial
        } else if !downedUnits.isEmpty, grid.mode == .towerExpedition {
            target = pickPrimaryTarget(for: enemy, candidates: downedUnits)
            priorityRule = .modeObjective
        } else {
            target = pickPrimaryTarget(for: enemy, candidates: aliveUnits)
            priorityRule = .modeObjective
        }

        let facing: Facing
        if let target {
            facing = Facing.from(origin: enemy.position, to: target.position, fallback: .west)
        } else {
            facing = .west
        }

        let template = EnemyCatalog.template(for: enemy.archetypeId)
        switch template.defaultLockType {
        case .relativeArea:
            let offsets = relativeOffsets(for: enemy.archetypeId, facing: facing)
            let pushVec: RelativeOffset? = (enemy.archetypeId == .woodenRammer || enemy.archetypeId == .batteringGiant)
                ? RelativeOffset(dx: facing.vector.dx, dy: facing.vector.dy)
                : nil
            return LockedIntent(
                intentId: intentId,
                enemyId: enemy.enemyId,
                lockType: .relativeArea,
                priorityRule: priorityRule,
                actionKind: template.defaultActionKind,
                originSnapshot: enemy.position,
                facing: facing,
                relativeOffsets: offsets,
                lineDirection: nil,
                absoluteTiles: [],
                estimatedDamage: enemy.stats.attack,
                pushVector: pushVec,
                createsTerrain: nil,
                cancelled: false
            )

        case .fixedLine:
            let vec = facing.vector
            let lineDir = LineDirection(dx: vec.dx, dy: vec.dy, maxSteps: enemy.stats.attackRangeMax)
            let pullVec: RelativeOffset? = (enemy.archetypeId == .chainHunter)
                ? RelativeOffset(dx: -vec.dx * 2, dy: -vec.dy * 2)
                : nil
            return LockedIntent(
                intentId: intentId,
                enemyId: enemy.enemyId,
                lockType: .fixedLine,
                priorityRule: priorityRule,
                actionKind: template.defaultActionKind,
                originSnapshot: enemy.position,
                facing: facing,
                relativeOffsets: [],
                lineDirection: lineDir,
                absoluteTiles: [],
                estimatedDamage: enemy.stats.attack,
                pushVector: pullVec,
                createsTerrain: nil,
                cancelled: false
            )

        case .absoluteTile:
            let center: GridCoord
            if let target {
                center = target.position
            } else {
                center = GridCoord(x: max(0, enemy.position.x - enemy.stats.attackRangeMax), y: enemy.position.y)
            }

            let tiles: [GridCoord]
            let terrainSpec: TerrainCreationSpec?
            if enemy.archetypeId == .stoneCatapult {
                // Tanda tambah 5 petak
                tiles = [
                    center,
                    center.offset(dx: -1, dy: 0),
                    center.offset(dx: 1, dy: 0),
                    center.offset(dx: 0, dy: -1),
                    center.offset(dx: 0, dy: 1)
                ].filter { grid.isInBounds($0) }
                terrainSpec = nil
            } else {
                // Pembawa Bara: 1 petak + Zona Api 2 putaran
                tiles = [center].filter { grid.isInBounds($0) }
                terrainSpec = TerrainCreationSpec(terrain: .fire, durationTurns: 2, damagePerTurn: 1)
            }

            return LockedIntent(
                intentId: intentId,
                enemyId: enemy.enemyId,
                lockType: .absoluteTile,
                priorityRule: priorityRule,
                actionKind: template.defaultActionKind,
                originSnapshot: enemy.position,
                facing: facing,
                relativeOffsets: [],
                lineDirection: nil,
                absoluteTiles: tiles,
                estimatedDamage: enemy.stats.attack,
                pushVector: nil,
                createsTerrain: terrainSpec,
                cancelled: false
            )
        }
    }

    /// Menghitung petak terdampak saat Fase 5 (`enemy_execution`) dengan menghormati 3 tipe kunci niat:
    /// - `relative_area`: mengikuti posisi terbaru musuh jika terdorong.
    /// - `fixed_line`: tetap di jalur lurus dari `originSnapshot`, mengenai objek penghalang pertama.
    /// - `absolute_tile`: jatuh di koordinat absolut; batal seluruhnya bila pelempar tumbang/jatuh jurang.
    static func resolveAffectedTiles(
        intent: LockedIntent,
        currentEnemy: Enemy?,
        grid: BattleGrid,
        roster: [Unit]
    ) -> ResolvedIntentImpact {
        guard !intent.cancelled else {
            return ResolvedIntentImpact(
                intentId: intent.intentId, enemyId: intent.enemyId, cancelled: true,
                affectedTiles: [], hitUnitIds: [], hitGate: false, gateDamage: 0
            )
        }

        // Jika musuh sudah mati sebelum Fase Eksekusi:
        // - absolute_tile & relative_area batal seluruhnya
        guard let enemy = currentEnemy, enemy.isAlive else {
            return ResolvedIntentImpact(
                intentId: intent.intentId, enemyId: intent.enemyId, cancelled: true,
                affectedTiles: [], hitUnitIds: [], hitGate: false, gateDamage: 0
            )
        }

        var tiles: [GridCoord] = []
        var hitUnits: [String] = []
        var hitGate = false

        switch intent.lockType {
        case .relativeArea:
            // Mengikuti posisi TERBARU musuh
            for off in intent.relativeOffsets {
                let c = enemy.position.offset(dx: off.dx, dy: off.dy)
                if grid.isInBounds(c) {
                    tiles.append(c)
                }
            }
            hitUnits = roster.filter { $0.state == .active && tiles.contains($0.position) }.map(\.unitId)
            hitGate = tiles.contains { grid.tile(at: $0)?.terrain == .gate }

        case .fixedLine:
            // Jalur terkunci dari `originSnapshot` sepanjang `lineDirection`, berhenti di objek pertama
            if let dir = intent.lineDirection {
                for step in 1...max(1, dir.maxSteps) {
                    let c = intent.originSnapshot.offset(dx: dir.dx * step, dy: dir.dy * step)
                    guard let tile = grid.tile(at: c) else { break }
                    tiles.append(c)
                    if tile.blocksLineOfSight {
                        break
                    }
                    if let unit = roster.first(where: { $0.state == .active && $0.position == c }) {
                        hitUnits.append(unit.unitId)
                        break
                    }
                    if tile.terrain == .gate {
                        hitGate = true
                        break
                    }
                }
            }

        case .absoluteTile:
            // Koordinat absolut tetap (pelempar sudah diverifikasi masih hidup di atas)
            tiles = intent.absoluteTiles.filter { grid.isInBounds($0) }
            hitUnits = roster.filter { $0.state == .active && tiles.contains($0.position) }.map(\.unitId)
            hitGate = tiles.contains { grid.tile(at: $0)?.terrain == .gate }
        }

        return ResolvedIntentImpact(
            intentId: intent.intentId,
            enemyId: intent.enemyId,
            cancelled: false,
            affectedTiles: tiles,
            hitUnitIds: hitUnits,
            hitGate: hitGate,
            gateDamage: hitGate ? enemy.stats.gateDamage : 0
        )
    }

    private static func pickSpecialClassTarget(for enemy: Enemy, units: [Unit], grid: BattleGrid) -> Unit? {
        switch enemy.archetypeId {
        case .swiftRaider:
            return units.min { a, b in
                if a.stats.defense != b.stats.defense { return a.stats.defense < b.stats.defense }
                return a.stats.hp < b.stats.hp
            }
        case .chainHunter:
            let onWall = units.filter { grid.tile(at: $0.position)?.terrain == .wall }
            return pickPrimaryTarget(for: enemy, candidates: onWall)
        case .emberBearer:
            let clustered = units.filter { u in
                units.contains { $0.unitId != u.unitId && $0.position.manhattanDistance(to: u.position) == 1 }
            }
            return pickPrimaryTarget(for: enemy, candidates: clustered)
        default:
            return nil
        }
    }

    private static func relativeOffsets(for archetype: EnemyArchetypeId, facing: Facing) -> [RelativeOffset] {
        let vec = facing.vector
        if archetype == .ironKnight {
            // Tebasan 3 petak vertikal depan
            if vec.dx != 0 {
                return [
                    RelativeOffset(dx: vec.dx, dy: -1),
                    RelativeOffset(dx: vec.dx, dy: 0),
                    RelativeOffset(dx: vec.dx, dy: 1)
                ]
            } else {
                return [
                    RelativeOffset(dx: -1, dy: vec.dy),
                    RelativeOffset(dx: 0, dy: vec.dy),
                    RelativeOffset(dx: 1, dy: vec.dy)
                ]
            }
        }
        if archetype == .batteringGiant {
            return [
                RelativeOffset(dx: vec.dx, dy: 0),
                RelativeOffset(dx: vec.dx, dy: -1),
                RelativeOffset(dx: vec.dx, dy: 1)
            ]
        }
        return [RelativeOffset(dx: vec.dx, dy: 0)]
    }
}
