import Foundation

enum AttackPositionRelation: String, Codable, Sendable {
    case front
    case side
    case back

    var multiplier: Double {
        switch self {
        case .front: return GameConstants.Combat.frontMultiplier
        case .side: return GameConstants.Combat.sideMultiplier
        case .back: return GameConstants.Combat.backMultiplier
        }
    }
}

enum SynergyId: String, Codable, CaseIterable, Sendable {
    case shieldWall = "dinding_perisai"
    case coordinatedFire = "tembakan_terkoordinasi"
    case commandGuard = "pengawal_komando"
    case tightFormation = "barisan_rapat"
    case baitAndExecutioner = "umpan_dan_eksekutor"
    case rescueNet = "jaring_penyelamat"

    var displayName: String {
        switch self {
        case .shieldWall: return "Dinding Perisai"
        case .coordinatedFire: return "Tembakan Terkoordinasi"
        case .commandGuard: return "Pengawal Komando"
        case .tightFormation: return "Barisan Rapat"
        case .baitAndExecutioner: return "Umpan dan Eksekutor"
        case .rescueNet: return "Jaring Penyelamat"
        }
    }
}

struct EffectiveUnitStats: Sendable {
    let maxHp: Int
    let attack: Int
    let defense: Int
    let moveRange: Int
    let attackRangeMin: Int
    let attackRangeMax: Int
    let wallCostOverride: Int?
    let bonusCollisionDamage: Int
}

struct DamageCalculationResult: Sendable, Equatable {
    let directDamage: Int
    let collisionDamage: Int
    let totalDamage: Int
    let positionRelation: AttackPositionRelation
    let positionMultiplier: Double
    let synergyMultiplier: Double
    let effectiveAttack: Int
    let effectiveDefense: Int
    let activeSynergies: [SynergyId]
}

struct PushResolutionResult: Sendable, Equatable {
    let movedTo: GridCoord?
    let collided: Bool
    let collisionDamage: Int
    let fellIntoPit: Bool
    let hitRubbleAt: GridCoord?
    let hitOtherActorId: String?
    let secondaryCollisionDamage: Int
    let triggeredTrapAt: GridCoord?
}

struct MoveUndoCheckResult: Sendable, Equatable {
    let locksUndo: Bool
    let triggeredTrap: Bool
    let pickedUpGearIds: [String]
}

enum DeathOutcome: String, Sendable, Equatable {
    case alive
    case downed
    case permanentDeath
}

/// Mesin tempur deterministik sesuai GDD Bagian 4, 5, 6 dan DATA_SCHEMA.json.
enum CombatEngine {
    // MARK: - Statistik Efektif (Anti Double Counting)

    static func equippedItems(for unit: Unit, in equipment: [EquipmentItem]) -> [EquipmentItem] {
        let ids = [unit.equipment.weaponOrToolId, unit.equipment.armorOrCharmId].compactMap { $0 }
        return equipment.filter { ids.contains($0.itemId) }
    }

    static func effectiveStats(
        for unit: Unit,
        on grid: BattleGrid,
        roster: [Unit],
        equipment: [EquipmentItem]
    ) -> EffectiveUnitStats {
        let items = equippedItems(for: unit, in: equipment)
        let bonusItemHp = items.reduce(0) { $0 + $1.modifiers.maxHp }
        let bonusItemAtk = items.reduce(0) { $0 + $1.modifiers.attack }
        let bonusItemDef = items.reduce(0) { $0 + $1.modifiers.defense }
        let bonusItemMove = items.reduce(0) { $0 + $1.modifiers.moveRange }
        let bonusItemCollision = items.reduce(0) { $0 + $1.modifiers.collisionDamage }
        let wallCostOverride = items.compactMap(\.modifiers.wallCostOverride).min()
            ?? (unit.traits.positive == .lightFooted ? 1 : nil)

        // Bonus jangkauan Tembok (+1)
        let onWall = grid.tile(at: unit.position)?.terrain == .wall
        let wallRangeBonus = onWall ? (grid.tile(at: unit.position)?.rangeBonus ?? 1) : 0

        // Pengurang gerak kelelahan (-1 jika ada fatigueStacks > 0)
        let fatiguePenalty = unit.status.fatigueStacks > 0 ? 1 : 0

        // Sifat positif: Naluri Penjaga (+1 DEF jika berjarak 1 petak dari rekan sekarat)
        let guardianBonus: Int
        if unit.traits.positive == .guardianInstinct &&
            roster.contains(where: { $0.unitId != unit.unitId && $0.status.isDowned && $0.position.manhattanDistance(to: unit.position) == 1 }) {
            guardianBonus = 1
        } else {
            guardianBonus = 0
        }

        // Sinergi: Pengawal Komando (radius 1 petak dari Kolom 1 gerbang => x <= 1) -> +1 DEF
        let commandGuardBonus = unit.position.x <= 1 ? 1 : 0

        let ironHandsBonus = unit.traits.positive == .ironHands ? 1 : 0

        return EffectiveUnitStats(
            maxHp: unit.stats.maxHp + unit.growth.bonusHp + bonusItemHp,
            attack: unit.stats.attack + unit.growth.bonusAttack + bonusItemAtk,
            defense: unit.stats.defense + unit.growth.bonusDefense + bonusItemDef + guardianBonus + commandGuardBonus,
            moveRange: max(1, unit.stats.moveRange + bonusItemMove - fatiguePenalty),
            attackRangeMin: unit.stats.attackRangeMin,
            attackRangeMax: unit.stats.attackRangeMax + wallRangeBonus,
            wallCostOverride: wallCostOverride,
            bonusCollisionDamage: bonusItemCollision + ironHandsBonus
        )
    }

    // MARK: - Arah Hadap & Relasi Posisi

    /// Menghitung relasi posisi serangan (depan / samping / belakang) relatif terhadap `defenderFacing`.
    /// Konsisten untuk kedua pihak (unit menyerang musuh maupun musuh menyerang unit).
    static func positionRelation(
        attackerPos: GridCoord,
        defenderPos: GridCoord,
        defenderFacing: Facing
    ) -> AttackPositionRelation {
        let dirFromDefender = Facing.from(origin: defenderPos, to: attackerPos, fallback: defenderFacing)
        if dirFromDefender == defenderFacing {
            return .front
        } else if dirFromDefender == defenderFacing.opposite {
            return .back
        } else {
            return .side
        }
    }

    /// Memperbarui arah hadap unit secara konsisten setelah bergerak atau beraksi.
    static func updatedFacing(from origin: GridCoord, to target: GridCoord, currentFacing: Facing) -> Facing {
        Facing.from(origin: origin, to: target, fallback: currentFacing)
    }

    // MARK: - Garis Pandang (Line of Sight)

    /// Memeriksa apakah garis pandang ortogonal/lurus bersih dari rintangan `blocksLineOfSight` (misal Puing).
    static func hasClearLineOfSight(from start: GridCoord, to end: GridCoord, on grid: BattleGrid) -> Bool {
        if start == end { return true }
        let dx = end.x - start.x
        let dy = end.y - start.y
        let steps = max(abs(dx), abs(dy))
        guard steps > 1 else { return true }

        // Bresenham sederhana untuk jalur lurus/miring tanpa melewati rintangan.
        for i in 1..<steps {
            let t = Double(i) / Double(steps)
            let x = Int((Double(start.x) + Double(dx) * t).rounded())
            let y = Int((Double(start.y) + Double(dy) * t).rounded())
            let coord = GridCoord(x: x, y: y)
            if coord == start || coord == end { continue }
            if let tile = grid.tile(at: coord), tile.blocksLineOfSight {
                return false
            }
        }
        return true
    }

    // MARK: - Evaluasi 6 Sinergi

    static func evaluateAttackSynergies(
        attacker: Unit,
        targetEnemy: Enemy,
        on grid: BattleGrid,
        roster: [Unit]
    ) -> (multiplier: Double, active: [SynergyId], extraCollisionDamage: Int) {
        // Goyah menghilangkan seluruh bonus sinergi
        if attacker.status.shakenTurnsLeft > 0 {
            return (1.0, [], 0)
        }
        // Kelemahan Sombong: kehilangan bonus sinergi bila bersebelahan dengan unit berpangkat lebih rendah
        if attacker.traits.flaw == .arrogant {
            let nextToLowerStar = roster.contains {
                $0.unitId != attacker.unitId &&
                $0.isActiveInBattle &&
                $0.stars < attacker.stars &&
                $0.position.manhattanDistance(to: attacker.position) == 1
            }
            if nextToLowerStar {
                return (1.0, [], 0)
            }
        }

        var bonus = 0.0
        var active: [SynergyId] = []
        var extraCollision = 0

        let activeAllies = roster.filter { $0.unitId != attacker.unitId && $0.isActiveInBattle }

        // 1. Tembakan Terkoordinasi: unit jarak jauh menembak target bersebelahan dengan sekutu -> 1.15 (+0.15)
        if attacker.classId == .sharpshooter {
            let allyAdjacentToTarget = activeAllies.contains {
                $0.position.manhattanDistance(to: targetEnemy.position) == 1
            }
            if allyAdjacentToTarget {
                active.append(.coordinatedFire)
                bonus += 0.15
            }
        }

        // 2. Barisan Rapat: Tombak Barisan tepat 1 petak di belakang (x - 1) Penjaga Perisai
        if attacker.classId == .lineLancer {
            let guardInFront = activeAllies.contains {
                $0.classId == .shieldGuard &&
                $0.position.y == attacker.position.y &&
                $0.position.x == attacker.position.x + 1
            }
            if guardInFront {
                active.append(.tightFormation)
                extraCollision += 1
            }
        }

        // 3. Umpan dan Eksekutor: Pengintai di sisi berseberangan musuh terhadap garis tembak Penembak Jitu -> 1.25
        if attacker.classId == .sharpshooter {
            let lineDir = Facing.from(origin: attacker.position, to: targetEnemy.position)
            let oppositeCoord = targetEnemy.position.offset(dx: lineDir.vector.dx, dy: lineDir.vector.dy)
            if activeAllies.contains(where: { $0.classId == .shadowScout && $0.position == oppositeCoord }) {
                active.append(.baitAndExecutioner)
                bonus = max(bonus, GameConstants.Combat.synergyMultiplierCap - 1.0)
            }
        }

        // 4. Ikatan Hutang Nyawa: +0.10 saat menyerang target bersebelahan dengan pasangan yang hidup
        let hasAdjacentBloodDebtPartner = attacker.bonds.contains { bond in
            bond.type == .bloodDebt && bond.partnerAlive &&
            activeAllies.contains(where: { $0.unitId == bond.partnerId && $0.position.manhattanDistance(to: targetEnemy.position) == 1 })
        }
        if hasAdjacentBloodDebtPartner {
            bonus += 0.10
        }

        let capped = min(GameConstants.Combat.synergyMultiplierCap, 1.0 + bonus)
        return (capped, active, extraCollision)
    }

    /// Evaluasi Dinding Perisai (2+ unit garis depan berdampingan vertikal -> -15% kerusakan masuk)
    static func hasShieldWall(unit: Unit, roster: [Unit]) -> Bool {
        guard unit.classId.isFrontline, unit.status.shakenTurnsLeft == 0 else { return false }
        return roster.contains { other in
            other.unitId != unit.unitId &&
            other.isActiveInBattle &&
            other.classId.isFrontline &&
            other.position.x == unit.position.x &&
            abs(other.position.y - unit.position.y) == 1
        }
    }

    /// Evaluasi Jaring Penyelamat saat Perawat membangkitkan rekan dalam radius 1 petak
    static func rescueNetBonus(revivedUnit: Unit, medic: Unit) -> (grantShield: Bool, refundMove: Bool) {
        guard medic.classId == .fieldMedic, medic.position.manhattanDistance(to: revivedUnit.position) <= 1 else {
            return (false, false)
        }
        return (
            grantShield: revivedUnit.classId == .shieldGuard,
            refundMove: revivedUnit.classId == .shadowScout
        )
    }

    /// Evaluasi Pengawal Komando (radius 1 petak dari gerbang benteng)
    static func isCommandGuardActive(for unit: Unit) -> Bool {
        unit.position.x <= 1
    }

    // MARK: - Rumus Kerusakan Inti

    /// Rumus wajib GDD:
    /// `floor(max(1, ATK - DEF) * M_posisi * M_sinergi) + Kerusakan Benturan`
    static func calculateDamage(
        attack: Int,
        defense: Int,
        positionRelation: AttackPositionRelation,
        synergyMultiplier: Double,
        collisionDamage: Int,
        isPatientMarksmanUnmoved: Bool = false,
        backstabMultiplierOverride: Double? = nil,
        backstabFlatBonus: Int = 0,
        isVengefulPenalty: Bool = false,
        targetOnWallReceivingRanged: Bool = false,
        targetHasShieldWall: Bool = false
    ) -> DamageCalculationResult {
        // Samping (1.15 / 1.20 Juru Bidik Sabar), Belakang (1.30 & abaikan 50% DEF)
        let posMult: Double
        let effectiveDef: Int

        switch positionRelation {
        case .front:
            posMult = GameConstants.Combat.frontMultiplier
            effectiveDef = max(0, defense)
        case .side:
            posMult = isPatientMarksmanUnmoved
                ? GameConstants.Combat.patientMarksmanSideMultiplier
                : GameConstants.Combat.sideMultiplier
            effectiveDef = max(0, defense)
        case .back:
            posMult = backstabMultiplierOverride ?? GameConstants.Combat.backMultiplier
            // Mengabaikan 50% Pertahanan target (dibulatkan ke bawah)
            effectiveDef = max(0, Int(floor(Double(defense) * (1.0 - GameConstants.Combat.backstabDefenseIgnoreRatio))))
        }

        let cappedSynergy = min(GameConstants.Combat.synergyMultiplierCap, max(1.0, synergyMultiplier))
        let baseDiff = max(1, attack - effectiveDef)
        var raw = Double(baseDiff) * posMult * cappedSynergy

        if isVengefulPenalty {
            raw *= 0.90
        }
        if targetOnWallReceivingRanged {
            raw *= (1.0 - GameConstants.Combat.wallRangedDamageReduction)
        }
        if targetHasShieldWall {
            raw *= 0.85
        }

        let direct = max(1, Int(floor(raw))) + (positionRelation == .back ? backstabFlatBonus : 0)
        let total = direct + max(0, collisionDamage)

        return DamageCalculationResult(
            directDamage: direct,
            collisionDamage: max(0, collisionDamage),
            totalDamage: total,
            positionRelation: positionRelation,
            positionMultiplier: posMult,
            synergyMultiplier: cappedSynergy,
            effectiveAttack: attack,
            effectiveDefense: effectiveDef,
            activeSynergies: []
        )
    }

    /// Hitung kerusakan saat Unit menyerang Musuh menggunakan seluruh modifier perlengkapan, sifat, posisi, dan sinergi.
    static func previewUnitAttack(
        attacker: Unit,
        target: Enemy,
        on grid: BattleGrid,
        roster: [Unit],
        equipment: [EquipmentItem],
        collisionDamageBase: Int = 0
    ) -> DamageCalculationResult {
        let stats = effectiveStats(for: attacker, on: grid, roster: roster, equipment: equipment)
        let items = equippedItems(for: attacker, in: equipment)
        let distance = attacker.position.manhattanDistance(to: target.position)
        let rel = positionRelation(attackerPos: attacker.position, defenderPos: target.position, defenderFacing: target.facing)
        let syn = evaluateAttackSynergies(attacker: attacker, targetEnemy: target, on: grid, roster: roster)

        var atk = stats.attack
        if distance == 2 {
            atk += items.compactMap(\.modifiers.attackAtRange2).reduce(0, +)
        }
        if !attacker.status.hasMoved {
            atk += items.compactMap(\.modifiers.attackIfUnmoved).reduce(0, +)
        }

        var def = target.stats.defense
        if target.properties.markedByCommander {
            def = max(0, def - 1)
        }
        if grid.tile(at: target.position)?.terrain == .wall {
            def = max(0, def - items.compactMap(\.modifiers.ignoreWallDef).reduce(0, +))
        }

        let isVengeful = attacker.traits.flaw == .vengeful &&
            attacker.status.lastAttackerEnemyId != nil &&
            attacker.status.lastAttackerEnemyId != target.enemyId

        let backOverride = items.compactMap(\.modifiers.backstabMultiplierOverride).max()
        let backFlat = items.compactMap(\.modifiers.backstabFlatDamage).reduce(0, +)
        let collision = collisionDamageBase > 0 ? collisionDamageBase + stats.bonusCollisionDamage + syn.extraCollisionDamage : 0

        var result = calculateDamage(
            attack: atk,
            defense: def,
            positionRelation: rel,
            synergyMultiplier: syn.multiplier,
            collisionDamage: collision,
            isPatientMarksmanUnmoved: attacker.traits.positive == .patientMarksman && !attacker.status.hasMoved,
            backstabMultiplierOverride: backOverride,
            backstabFlatBonus: backFlat,
            isVengefulPenalty: isVengeful
        )
        result = DamageCalculationResult(
            directDamage: result.directDamage,
            collisionDamage: result.collisionDamage,
            totalDamage: result.totalDamage,
            positionRelation: result.positionRelation,
            positionMultiplier: result.positionMultiplier,
            synergyMultiplier: result.synergyMultiplier,
            effectiveAttack: result.effectiveAttack,
            effectiveDefense: result.effectiveDefense,
            activeSynergies: syn.active
        )
        return result
    }

    // MARK: - Resolusi Dorongan & Benturan

    static func resolvePush(
        targetPos: GridCoord,
        direction: RelativeOffset,
        isGiant: Bool,
        immuneFrontPush: Bool,
        markedOrShaken: Bool,
        canBypassFrontImmunityWithItem: Bool = false,
        baseCollisionBonus: Int = 0,
        on grid: BattleGrid
    ) -> PushResolutionResult {
        // Raksasa kebal dorongan tunggal; Elit kebal dorongan depan kecuali ditandai/goyah/item elit
        if isGiant {
            return PushResolutionResult(
                movedTo: nil, collided: false, collisionDamage: 0,
                fellIntoPit: false, hitRubbleAt: nil, hitOtherActorId: nil,
                secondaryCollisionDamage: 0, triggeredTrapAt: nil
            )
        }
        if immuneFrontPush && !markedOrShaken && !canBypassFrontImmunityWithItem {
            return PushResolutionResult(
                movedTo: nil, collided: false, collisionDamage: 0,
                fellIntoPit: false, hitRubbleAt: nil, hitOtherActorId: nil,
                secondaryCollisionDamage: 0, triggeredTrapAt: nil
            )
        }

        let destination = targetPos.offset(dx: direction.dx, dy: direction.dy)
        guard let destTile = grid.tile(at: destination) else {
            // Menabrak tepi luar papan = benturan dinding
            return PushResolutionResult(
                movedTo: nil, collided: true,
                collisionDamage: GameConstants.Combat.defaultCollisionDamage + baseCollisionBonus,
                fellIntoPit: false, hitRubbleAt: nil, hitOtherActorId: nil,
                secondaryCollisionDamage: 0, triggeredTrapAt: nil
            )
        }

        if destTile.terrain == .pit {
            return PushResolutionResult(
                movedTo: destination, collided: false, collisionDamage: 0,
                fellIntoPit: true, hitRubbleAt: nil, hitOtherActorId: nil,
                secondaryCollisionDamage: 0, triggeredTrapAt: nil
            )
        }

        if destTile.terrain == .rubble {
            let rubbleDmg = (destTile.collisionDamage ?? GameConstants.Combat.rubbleCollisionDamage) + baseCollisionBonus
            return PushResolutionResult(
                movedTo: nil, collided: true, collisionDamage: rubbleDmg,
                fellIntoPit: false, hitRubbleAt: destination, hitOtherActorId: nil,
                secondaryCollisionDamage: 0, triggeredTrapAt: nil
            )
        }

        if !destTile.passable {
            return PushResolutionResult(
                movedTo: nil, collided: true,
                collisionDamage: GameConstants.Combat.defaultCollisionDamage + baseCollisionBonus,
                fellIntoPit: false, hitRubbleAt: nil, hitOtherActorId: nil,
                secondaryCollisionDamage: 0, triggeredTrapAt: nil
            )
        }

        if let occupant = destTile.occupantId {
            let dmg = GameConstants.Combat.defaultCollisionDamage + baseCollisionBonus
            return PushResolutionResult(
                movedTo: nil, collided: true, collisionDamage: dmg,
                fellIntoPit: false, hitRubbleAt: nil, hitOtherActorId: occupant,
                secondaryCollisionDamage: 1, triggeredTrapAt: nil
            )
        }

        let trapTriggered = (destTile.terrain == .trap && (destTile.trapState?.armed ?? false)) ? destination : nil
        return PushResolutionResult(
            movedTo: destination, collided: false, collisionDamage: 0,
            fellIntoPit: false, hitRubbleAt: nil, hitOtherActorId: nil,
            secondaryCollisionDamage: 0, triggeredTrapAt: trapTriggered
        )
    }

    // MARK: - Kematian Permanen 2 Lapis & Perlengkapan Jatuh

    static func applyDamageToUnit(
        unit: inout Unit,
        damage: Int,
        maxHp: Int,
        fellIntoPit: Bool = false,
        fromStandardAttack: Bool = true,
        hasWholeShadowCloak: Bool = false
    ) -> DeathOutcome {
        if fellIntoPit {
            unit.stats.hp = 0
            unit.status.isDowned = false
            unit.state = .dead
            return .permanentDeath
        }

        let remaining = max(0, damage)
        if unit.status.shieldStacks > 0 && remaining > 0 {
            unit.status.shieldStacks -= 1
            return unit.status.isDowned ? .downed : .alive
        }

        // Lapis 2 langsung bila unit sedang Sekarat kembali menerima serangan
        if unit.status.isDowned && remaining > 0 {
            unit.stats.hp = 0
            unit.status.isDowned = false
            unit.state = .dead
            return .permanentDeath
        }

        // Kematian instan bila serangan tunggal melampaui maxHp sekaligus (kecuali Jubah Bayangan Utuh)
        if fromStandardAttack && remaining > maxHp && !hasWholeShadowCloak {
            unit.stats.hp = 0
            unit.status.isDowned = false
            unit.state = .dead
            return .permanentDeath
        }

        unit.stats.hp = max(0, unit.stats.hp - remaining)
        if unit.stats.hp == 0 {
            unit.status.isDowned = true
            unit.status.downedTurnsLeft = 1
            return .downed
        }

        // Kelemahan Pengecut: langsung goyah 1 putaran saat HP di bawah separuh
        if unit.traits.flaw == .coward && unit.stats.hp * 2 < maxHp && unit.status.shakenTurnsLeft == 0 {
            if unit.status.relicImmunityAvailable {
                unit.status.relicImmunityAvailable = false
            } else {
                unit.status.shakenTurnsLeft = 1
            }
        }
        return .alive
    }

    /// Menjatuhkan seluruh perlengkapan unit yang gugur permanen ke petak kematian bertanda Tekad Pendahulu.
    static func dropUnitGearOnDeath(
        unit: inout Unit,
        at tileCoord: GridCoord,
        stageLabel: String,
        grid: inout BattleGrid,
        equipment: inout [EquipmentItem]
    ) -> [String] {
        var droppedIds: [String] = []
        let slots = [unit.equipment.weaponOrToolId, unit.equipment.armorOrCharmId].compactMap { $0 }
        for itemId in slots {
            if let idx = equipment.firstIndex(where: { $0.itemId == itemId }) {
                equipment[idx].location = EquipmentLocation(type: .groundDrop, ownerUnitId: nil, tile: tileCoord)
                equipment[idx].relic = RelicInfo(
                    isRelic: true,
                    tag: "tekad_pendahulu",
                    previousOwnerId: unit.unitId,
                    previousOwnerName: unit.name,
                    lostAtWaveOrFloor: stageLabel
                )
                droppedIds.append(itemId)
            }
        }
        unit.equipment.weaponOrToolId = nil
        unit.equipment.armorOrCharmId = nil
        grid.updateTile(at: tileCoord) { tile in
            tile.droppedGearIds.append(contentsOf: droppedIds)
        }
        return droppedIds
    }

    /// Memeriksa apakah langkah gerak unit memicu perangkap atau mengambil perlengkapan jatuh.
    /// Jika ya, `undoBuffer` wajib otomatis terkunci.
    static func checkMoveUndoLock(at coord: GridCoord, grid: BattleGrid) -> MoveUndoCheckResult {
        guard let tile = grid.tile(at: coord) else {
            return MoveUndoCheckResult(locksUndo: false, triggeredTrap: false, pickedUpGearIds: [])
        }
        let trapArmed = tile.terrain == .trap && (tile.trapState?.armed ?? false)
        let dropped = tile.droppedGearIds
        return MoveUndoCheckResult(
            locksUndo: trapArmed || !dropped.isEmpty,
            triggeredTrap: trapArmed,
            pickedUpGearIds: dropped
        )
    }
}
