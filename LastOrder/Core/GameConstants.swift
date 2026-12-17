import Foundation

/// Konstanta permainan terpusat sesuai GDD dan DATA_SCHEMA.json.
enum GameConstants {
    static let schemaVersion = "1.0.0"

    enum Grid {
        static let fortressCols = 10
        static let fortressRows = 6
        static let expeditionCols7 = 7
        static let expeditionRows7 = 7
        static let expeditionCols8 = 8
        static let expeditionRows8 = 8
        static let minimumTilePoints: Double = 44.0
    }

    enum Combat {
        static let frontMultiplier: Double = 1.0
        static let sideMultiplier: Double = 1.15
        static let patientMarksmanSideMultiplier: Double = 1.20
        static let backMultiplier: Double = 1.30
        static let backstabDefenseIgnoreRatio: Double = 0.5
        static let synergyMultiplierCap: Double = 1.25
        static let wallRangedDamageReduction: Double = 0.20
        static let giantFallDamage: Int = 5
        static let defaultCollisionDamage: Int = 1
        static let rubbleCollisionDamage: Int = 2
        static let totalWaves: Int = 6
        static let maxExpeditionUnits: Int = 4
        static let totalExpeditionFloors: Int = 6
    }

    enum Toughness {
        static func maxSlots(forStars stars: Int) -> Int {
            switch stars {
            case 1, 2: return 3
            case 3: return 2
            default: return 1
            }
        }
    }

    enum Recruitment {
        static let regularCostCoins = 30
        static let roleSelectionCostCoins = 55
        static let roleSelectionCostLv2Coins = 45
        static let pityThreeStarAt = 6
        static let pityThreeStarChancePercent = 80
        static let pityFourStarAt = 21

        static let baseRarityPercent: [(stars: Int, weight: Int)] = [
            (1, 55),
            (2, 30),
            (3, 12),
            (4, 3)
        ]

        static let level3RarityPercent: [(stars: Int, weight: Int)] = [
            (1, 50),
            (2, 35),
            (3, 12),
            (4, 3)
        ]

        static let classWeightsPercent: [(classId: UnitClassId, weight: Int)] = [
            (.shieldGuard, 24),
            (.lineLancer, 24),
            (.sharpshooter, 20),
            (.shadowScout, 16),
            (.fieldMedic, 16)
        ]

        static func dismissRefund(forStars stars: Int, barracksLevel: Int) -> Int {
            let base: Int
            switch stars {
            case 1: base = 10
            case 2: base = 15
            case 3: base = 20
            default: base = 25
            }
            return barracksLevel >= 2 ? base + 5 : base
        }
    }

    enum Economy {
        static let gateRepairCostCoins = 20
        static let healCostCoins = 25
        static let healCostLv2Coins = 20
        static let trainCostCoins = 25
        static let trainCostLv2Coins = 20
        static let simulationCostCoins = 40
        static let simulationCostCores = 1
        static let extraTrapCostCoins = 15
        static let extraTrapCostIron = 1
        static let forgeStarterCostCoins = 35
        static let forgeStarterCostIron = 2

        static let sellIronCoins = 5
        static let sellFiberCoins = 5
        static let sellTowerCoreCoins = 20

        static let sessionClearBonusCoins = 50
        static let sessionClearBonusPerGateHp = 5
    }
}
