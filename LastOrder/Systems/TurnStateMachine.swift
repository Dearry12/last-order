import Foundation

enum TurnActionError: Error, LocalizedError {
    case invalidPhase(expected: TurnPhase, actual: TurnPhase)
    case noCommanderChargeRemaining
    case stubbornUnitRefusesSwap
    case unitNotFound
    case enemyNotFound
    case cannotUndoMove
    case targetOutOfRange
    case tileOccupiedOrBlocked
    case trapNotArmed

    var errorDescription: String? {
        switch self {
        case .invalidPhase(let expected, let actual):
            return "Fase tidak valid: diharapkan \(expected.displayName), saat ini \(actual.displayName)."
        case .noCommanderChargeRemaining:
            return "Jatah Perintah Komandan putaran ini sudah habis."
        case .stubbornUnitRefusesSwap:
            return "Unit dengan sifat Keras Kepala menolak Tukar Posisi kecuali saat sekarat."
        case .unitNotFound: return "Unit tidak ditemukan."
        case .enemyNotFound: return "Musuh tidak ditemukan."
        case .cannotUndoMove: return "Langkah gerak tidak dapat dibatalkan karena aksi sudah terkunci."
        case .targetOutOfRange: return "Sasaran berada di luar jangkauan."
        case .tileOccupiedOrBlocked: return "Petak tujuan tidak dapat ditempati."
        case .trapNotArmed: return "Tidak ada perangkap aktif di petak tersebut."
        }
    }
}

/// Mengelola state machine 6 fase deterministik, 4 Perintah Komandan, dan buffer Batalkan Langkah Gerak.
enum TurnStateMachine {
    /// Berpindah ke fase berikutnya dalam urutan ketat 6 fase.
    @discardableResult
    static func advancePhase(snapshot: inout AutoSaveSnapshot) -> TurnPhase {
        let next = snapshot.appContext.turnPhase.next
        snapshot.appContext.turnPhase = next

        if next == .enemyIntent {
            snapshot.appContext.turnNumber += 1
            snapshot.fortressState.commanderCharges.remaining = snapshot.fortressState.commanderCharges.maxPerTurn
            snapshot.undoBuffer = .empty
            resetUnitsForNewTurn(roster: &snapshot.roster)
            generateEnemyIntents(snapshot: &snapshot)
        } else if next == .playerTurn {
            snapshot.undoBuffer = .empty
        } else if next == .environmentResolution {
            snapshot.undoBuffer = .empty
            snapshot.activeBattle?.pendingPreviewTarget = nil
        }

        snapshot.commitSequence += 1
        return next
    }

    static func resetUnitsForNewTurn(roster: inout [Unit]) {
        for i in roster.indices where roster[i].state == .active {
            roster[i].status.hasMoved = false
            roster[i].status.hasActed = false
            if roster[i].status.shakenTurnsLeft > 0 {
                roster[i].status.shakenTurnsLeft -= 1
            }
            if roster[i].status.isDowned && roster[i].status.downedTurnsLeft > 0 {
                roster[i].status.downedTurnsLeft -= 1
            }
        }
    }

    // MARK: - Fase 1: Niat Musuh

    static func generateEnemyIntents(snapshot: inout AutoSaveSnapshot) {
        guard var battle = snapshot.activeBattle else { return }
        var intents: [LockedIntent] = []
        for i in battle.enemies.indices where battle.enemies[i].isAlive {
            let intent = EnemyAISystem.lockIntent(
                for: battle.enemies[i],
                intentNumber: i + 1,
                grid: battle.grid,
                roster: snapshot.roster
            )
            battle.enemies[i].facing = intent.facing
            battle.enemies[i].intentId = intent.intentId
            intents.append(intent)
        }
        battle.lockedIntents = intents
        snapshot.activeBattle = battle
    }

    // MARK: - Fase 2: Empat Perintah Komandan

    static func executeCommanderOrder(
        _ order: CommanderOrderType,
        targetUnitId: String? = nil,
        swapPartnerId: String? = nil,
        targetEnemyId: String? = nil,
        targetCoord: GridCoord? = nil,
        snapshot: inout AutoSaveSnapshot
    ) throws {
        guard snapshot.appContext.turnPhase == .commanderOrder || snapshot.appContext.turnPhase == .playerTurn else {
            throw TurnActionError.invalidPhase(expected: .commanderOrder, actual: snapshot.appContext.turnPhase)
        }
        guard snapshot.fortressState.commanderCharges.remaining > 0 else {
            throw TurnActionError.noCommanderChargeRemaining
        }
        guard var battle = snapshot.activeBattle else { return }

        switch order {
        case .swapPosition:
            guard let idA = targetUnitId, let idB = swapPartnerId,
                  let idxA = snapshot.roster.firstIndex(where: { $0.unitId == idA }),
                  let idxB = snapshot.roster.firstIndex(where: { $0.unitId == idB }) else {
                throw TurnActionError.unitNotFound
            }
            let unitA = snapshot.roster[idxA]
            let unitB = snapshot.roster[idxB]
            if (unitA.traits.flaw == .stubborn && !unitA.status.isDowned) ||
               (unitB.traits.flaw == .stubborn && !unitB.status.isDowned) {
                throw TurnActionError.stubbornUnitRefusesSwap
            }
            let posA = unitA.position
            let posB = unitB.position
            snapshot.roster[idxA].position = posB
            snapshot.roster[idxB].position = posA
            snapshot.roster[idxA].facing = CombatEngine.updatedFacing(from: posA, to: posB, currentFacing: unitA.facing)
            snapshot.roster[idxB].facing = CombatEngine.updatedFacing(from: posB, to: posA, currentFacing: unitB.facing)
            battle.grid.setOccupant(idB, at: posA)
            battle.grid.setOccupant(idA, at: posB)

        case .emergencyShield:
            guard let id = targetUnitId,
                  let idx = snapshot.roster.firstIndex(where: { $0.unitId == id }) else {
                throw TurnActionError.unitNotFound
            }
            snapshot.roster[idx].status.shieldStacks += 1

        case .triggerTrap:
            guard let coord = targetCoord,
                  let tile = battle.grid.tile(at: coord),
                  tile.terrain == .trap,
                  let trap = tile.trapState,
                  trap.armed else {
                throw TurnActionError.trapNotArmed
            }
            battle.grid.updateTile(at: coord) { $0.trapState?.armed = false }
            if let enemyIdx = battle.enemies.firstIndex(where: { $0.position == coord && $0.isAlive }) {
                battle.enemies[enemyIdx].stats.hp = max(0, battle.enemies[enemyIdx].stats.hp - trap.damage)
                if trap.rootsTarget {
                    battle.enemies[enemyIdx].properties.rootedTurnsLeft = 1
                }
                if !battle.enemies[enemyIdx].isAlive {
                    battle.grid.clearOccupant(battle.enemies[enemyIdx].enemyId)
                }
            }

        case .markPriority:
            guard let id = targetEnemyId,
                  let idx = battle.enemies.firstIndex(where: { $0.enemyId == id && $0.isAlive }) else {
                throw TurnActionError.enemyNotFound
            }
            battle.enemies[idx].properties.markedByCommander = true
            battle.enemies[idx].properties.pushDisabledThisTurn = true
        }

        snapshot.fortressState.commanderCharges.remaining -= 1
        snapshot.activeBattle = battle
        snapshot.commitSequence += 1
    }

    // MARK: - Fase 3: Gerak & Batalkan Langkah Gerak

    @discardableResult
    static func moveUnit(
        unitId: String,
        to destination: GridCoord,
        snapshot: inout AutoSaveSnapshot
    ) throws -> MoveUndoCheckResult {
        guard snapshot.appContext.turnPhase == .playerTurn else {
            throw TurnActionError.invalidPhase(expected: .playerTurn, actual: snapshot.appContext.turnPhase)
        }
        guard var battle = snapshot.activeBattle else {
            throw TurnActionError.tileOccupiedOrBlocked
        }
        guard let idx = snapshot.roster.firstIndex(where: { $0.unitId == unitId && $0.isActiveInBattle }) else {
            throw TurnActionError.unitNotFound
        }
        guard let destTile = battle.grid.tile(at: destination), destTile.passable, destTile.occupantId == nil else {
            throw TurnActionError.tileOccupiedOrBlocked
        }

        let origin = snapshot.roster[idx].position
        let originFacing = snapshot.roster[idx].facing

        // Perbarui posisi & arah hadap secara konsisten
        battle.grid.clearOccupant(unitId)
        snapshot.roster[idx].position = destination
        snapshot.roster[idx].facing = CombatEngine.updatedFacing(from: origin, to: destination, currentFacing: originFacing)
        snapshot.roster[idx].status.hasMoved = true
        battle.grid.setOccupant(unitId, at: destination)

        // Cek apakah langkah memicu perangkap atau mengambil perlengkapan jatuh
        let undoCheck = CombatEngine.checkMoveUndoLock(at: destination, grid: battle.grid)

        if !undoCheck.pickedUpGearIds.isEmpty {
            for itemId in undoCheck.pickedUpGearIds {
                if let eqIdx = snapshot.equipment.firstIndex(where: { $0.itemId == itemId }) {
                    snapshot.equipment[eqIdx].location = EquipmentLocation(type: .storage, ownerUnitId: nil, tile: nil)
                }
            }
            battle.grid.updateTile(at: destination) { $0.droppedGearIds.removeAll() }
        }

        if undoCheck.locksUndo {
            // Otomatis kunci undoBuffer bila perangkap terpicu atau gear jatuh diambil
            snapshot.undoBuffer = UndoBuffer(
                canUndoMove: false,
                actionCommitted: true,
                unitId: unitId,
                originTile: nil,
                originFacing: nil
            )
        } else {
            snapshot.undoBuffer = UndoBuffer(
                canUndoMove: true,
                actionCommitted: false,
                unitId: unitId,
                originTile: origin,
                originFacing: originFacing
            )
        }

        battle.pendingPreviewTarget = nil
        snapshot.activeBattle = battle
        snapshot.commitSequence += 1
        return undoCheck
    }

    static func undoLastMove(snapshot: inout AutoSaveSnapshot) throws {
        guard snapshot.undoBuffer.canUndoMove,
              !snapshot.undoBuffer.actionCommitted,
              let unitId = snapshot.undoBuffer.unitId,
              let origin = snapshot.undoBuffer.originTile,
              let originFacing = snapshot.undoBuffer.originFacing,
              var battle = snapshot.activeBattle,
              let idx = snapshot.roster.firstIndex(where: { $0.unitId == unitId }) else {
            throw TurnActionError.cannotUndoMove
        }

        battle.grid.clearOccupant(unitId)
        snapshot.roster[idx].position = origin
        snapshot.roster[idx].facing = originFacing
        snapshot.roster[idx].status.hasMoved = false
        battle.grid.setOccupant(unitId, at: origin)

        snapshot.undoBuffer = .empty
        battle.pendingPreviewTarget = nil
        snapshot.activeBattle = battle
        snapshot.commitSequence += 1
    }

    // MARK: - Fase 4: Resolusi Lingkungan

    static func resolveEnvironment(snapshot: inout AutoSaveSnapshot) {
        guard var battle = snapshot.activeBattle else { return }

        for i in battle.grid.tiles.indices {
            if let effect = battle.grid.tiles[i].statusEffect, effect.type == "burn" {
                let coord = battle.grid.tiles[i].coord
                if let enemyIdx = battle.enemies.firstIndex(where: { $0.position == coord && $0.isAlive }) {
                    battle.enemies[enemyIdx].stats.hp = max(0, battle.enemies[enemyIdx].stats.hp - effect.damagePerTurn)
                }
                if let unitIdx = snapshot.roster.firstIndex(where: { $0.position == coord && $0.state == .active }) {
                    let fireImmune = CombatEngine.equippedItems(for: snapshot.roster[unitIdx], in: snapshot.equipment)
                        .contains(where: { $0.specialEffectId == "fire_immune" })
                    if !fireImmune {
                        let stats = CombatEngine.effectiveStats(for: snapshot.roster[unitIdx], on: battle.grid, roster: snapshot.roster, equipment: snapshot.equipment)
                        _ = CombatEngine.applyDamageToUnit(unit: &snapshot.roster[unitIdx], damage: effect.damagePerTurn, maxHp: stats.maxHp)
                    }
                }

                var updated = effect
                updated.remainingTurns -= 1
                if updated.remainingTurns <= 0 {
                    battle.grid.tiles[i].statusEffect = nil
                    if battle.grid.tiles[i].terrain == .fire {
                        battle.grid.tiles[i].terrain = .open
                    }
                } else {
                    battle.grid.tiles[i].statusEffect = updated
                }
            }
        }

        snapshot.activeBattle = battle
    }
}
