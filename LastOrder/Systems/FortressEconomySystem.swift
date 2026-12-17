import Foundation

enum FacilityType: String, Codable, CaseIterable, Sendable {
    case gateAndWall
    case barracks
    case trainingGround
    case fieldHospital
    case recruitmentAndMemorial

    var displayName: String {
        switch self {
        case .gateAndWall: return "Gerbang & Tembok"
        case .barracks: return "Barak Pasukan"
        case .trainingGround: return "Lapangan Latih"
        case .fieldHospital: return "Rumah Sakit Lapangan"
        case .recruitmentAndMemorial: return "Pos Rekrutmen & Memorial"
        }
    }
}

struct FacilityUpgradeCost: Sendable, Equatable {
    let coins: Int
    let iron: Int
    let fiber: Int
    let towerCore: Int
    let requiredCompletedRuns: Int
}

enum EconomyError: Error, LocalizedError {
    case insufficientResources
    case alreadyMaxLevel
    case requiresCompletedRuns(Int)
    case gateAlreadyFull
    case unitNotFound

    var errorDescription: String? {
        switch self {
        case .insufficientResources: return "Sumber daya tidak mencukupi."
        case .alreadyMaxLevel: return "Fasilitas sudah mencapai Level 3."
        case .requiresCompletedRuns(let runs): return "Membutuhkan minimal \(runs) sesi selesai."
        case .gateAlreadyFull: return "Daya tahan gerbang sudah penuh."
        case .unitNotFound: return "Unit tidak ditemukan."
        }
    }
}

struct WaveRewardSummary: Sendable, Equatable {
    let baseCoins: Int
    let intactGateBonus: Int
    let tacticalBonus: Int
    let clearBonus: Int
    var totalCoins: Int { baseCoins + intactGateBonus + tacticalBonus + clearBonus }
}

/// Sistem ekonomi benteng: hadiah gelombang, biaya persiapan, dan 5 fasilitas Level 1–3.
enum FortressEconomySystem {
    static func waveReward(
        waveNumber: Int,
        gateTookDamage: Bool,
        noUnitDied: Bool,
        defeatedElite: Bool,
        gateHpRemaining: Int
    ) -> WaveRewardSummary {
        let def = WaveCatalog.wave(waveNumber)
        let intactBonus = gateTookDamage ? 0 : def.intactGateBonus
        let tacticalBonus: Int
        if def.tacticalBonusRequiresElite {
            tacticalBonus = defeatedElite ? def.tacticalBonus : 0
        } else {
            tacticalBonus = noUnitDied ? def.tacticalBonus : 0
        }
        let clearBonus = waveNumber == GameConstants.Combat.totalWaves
            ? GameConstants.Economy.sessionClearBonusCoins + (max(0, gateHpRemaining) * GameConstants.Economy.sessionClearBonusPerGateHp)
            : 0
        return WaveRewardSummary(
            baseCoins: def.baseCoins,
            intactGateBonus: intactBonus,
            tacticalBonus: tacticalBonus,
            clearBonus: clearBonus
        )
    }

    static func currentLevel(of facility: FacilityType, in levels: FacilityLevels) -> Int {
        switch facility {
        case .gateAndWall: return levels.gateAndWall
        case .barracks: return levels.barracks
        case .trainingGround: return levels.trainingGround
        case .fieldHospital: return levels.fieldHospital
        case .recruitmentAndMemorial: return levels.recruitmentAndMemorial
        }
    }

    static func upgradeCost(for facility: FacilityType, targetLevel: Int) -> FacilityUpgradeCost? {
        switch (facility, targetLevel) {
        case (.gateAndWall, 2):
            return FacilityUpgradeCost(coins: 90, iron: 4, fiber: 0, towerCore: 0, requiredCompletedRuns: 0)
        case (.gateAndWall, 3):
            return FacilityUpgradeCost(coins: 150, iron: 8, fiber: 0, towerCore: 2, requiredCompletedRuns: 2)
        case (.barracks, 2):
            return FacilityUpgradeCost(coins: 70, iron: 3, fiber: 0, towerCore: 0, requiredCompletedRuns: 0)
        case (.barracks, 3):
            return FacilityUpgradeCost(coins: 120, iron: 6, fiber: 0, towerCore: 1, requiredCompletedRuns: 2)
        case (.trainingGround, 2):
            return FacilityUpgradeCost(coins: 80, iron: 3, fiber: 0, towerCore: 1, requiredCompletedRuns: 0)
        case (.trainingGround, 3):
            return FacilityUpgradeCost(coins: 140, iron: 5, fiber: 0, towerCore: 3, requiredCompletedRuns: 2)
        case (.fieldHospital, 2):
            return FacilityUpgradeCost(coins: 65, iron: 2, fiber: 2, towerCore: 0, requiredCompletedRuns: 0)
        case (.fieldHospital, 3):
            return FacilityUpgradeCost(coins: 115, iron: 4, fiber: 4, towerCore: 1, requiredCompletedRuns: 2)
        case (.recruitmentAndMemorial, 2):
            return FacilityUpgradeCost(coins: 85, iron: 3, fiber: 0, towerCore: 1, requiredCompletedRuns: 0)
        case (.recruitmentAndMemorial, 3):
            return FacilityUpgradeCost(coins: 145, iron: 6, fiber: 0, towerCore: 2, requiredCompletedRuns: 2)
        default:
            return nil
        }
    }

    static func upgradeFacility(_ facility: FacilityType, snapshot: inout AutoSaveSnapshot) throws {
        let current = currentLevel(of: facility, in: snapshot.fortressState.facilities)
        guard current < 3, let cost = upgradeCost(for: facility, targetLevel: current + 1) else {
            throw EconomyError.alreadyMaxLevel
        }

        let completedRuns = snapshot.fortressState.completedRunsCount ?? 0
        guard completedRuns >= cost.requiredCompletedRuns else {
            throw EconomyError.requiresCompletedRuns(cost.requiredCompletedRuns)
        }

        let res = snapshot.fortressState.resources
        guard res.coins >= cost.coins && res.iron >= cost.iron && res.fiber >= cost.fiber && res.towerCore >= cost.towerCore else {
            throw EconomyError.insufficientResources
        }

        snapshot.fortressState.resources.coins -= cost.coins
        snapshot.fortressState.resources.iron -= cost.iron
        snapshot.fortressState.resources.fiber -= cost.fiber
        snapshot.fortressState.resources.towerCore -= cost.towerCore

        switch facility {
        case .gateAndWall:
            snapshot.fortressState.facilities.gateAndWall = current + 1
            snapshot.fortressState.gateMaxHp = snapshot.fortressState.facilities.maxGateHp
        case .barracks:
            snapshot.fortressState.facilities.barracks = current + 1
        case .trainingGround:
            snapshot.fortressState.facilities.trainingGround = current + 1
        case .fieldHospital:
            snapshot.fortressState.facilities.fieldHospital = current + 1
        case .recruitmentAndMemorial:
            snapshot.fortressState.facilities.recruitmentAndMemorial = current + 1
        }
        snapshot.commitSequence += 1
    }

    static func repairGate(points: Int = 1, snapshot: inout AutoSaveSnapshot) throws {
        guard snapshot.fortressState.gateHp < snapshot.fortressState.gateMaxHp else {
            throw EconomyError.gateAlreadyFull
        }
        let cost = GameConstants.Economy.gateRepairCostCoins * points
        guard snapshot.fortressState.resources.coins >= cost else {
            throw EconomyError.insufficientResources
        }
        snapshot.fortressState.resources.coins -= cost
        snapshot.fortressState.gateHp = min(snapshot.fortressState.gateMaxHp, snapshot.fortressState.gateHp + points)
        snapshot.commitSequence += 1
    }

    static func healAndRestUnit(unitId: String, useFiberIfAvailable: Bool = false, snapshot: inout AutoSaveSnapshot) throws {
        guard let idx = snapshot.roster.firstIndex(where: { $0.unitId == unitId && $0.isAlive }) else {
            throw EconomyError.unitNotFound
        }
        let hospitalLv = snapshot.fortressState.facilities.fieldHospital
        if useFiberIfAvailable && hospitalLv >= 2 && snapshot.fortressState.resources.fiber >= 1 {
            snapshot.fortressState.resources.fiber -= 1
        } else {
            let cost = hospitalLv >= 2 ? GameConstants.Economy.healCostLv2Coins : GameConstants.Economy.healCostCoins
            guard snapshot.fortressState.resources.coins >= cost else {
                throw EconomyError.insufficientResources
            }
            snapshot.fortressState.resources.coins -= cost
        }
        snapshot.roster[idx].stats.hp = snapshot.roster[idx].stats.maxHp
        snapshot.roster[idx].status.fatigueStacks = max(0, snapshot.roster[idx].status.fatigueStacks - 1)
        snapshot.roster[idx].status.shakenTurnsLeft = 0
        snapshot.commitSequence += 1
    }

    static func sellMaterial(iron: Int = 0, fiber: Int = 0, towerCore: Int = 0, snapshot: inout AutoSaveSnapshot) throws {
        guard snapshot.fortressState.resources.iron >= iron,
              snapshot.fortressState.resources.fiber >= fiber,
              snapshot.fortressState.resources.towerCore >= towerCore else {
            throw EconomyError.insufficientResources
        }
        snapshot.fortressState.resources.iron -= iron
        snapshot.fortressState.resources.fiber -= fiber
        snapshot.fortressState.resources.towerCore -= towerCore
        snapshot.fortressState.resources.coins +=
            iron * GameConstants.Economy.sellIronCoins +
            fiber * GameConstants.Economy.sellFiberCoins +
            towerCore * GameConstants.Economy.sellTowerCoreCoins
        snapshot.commitSequence += 1
    }
}
