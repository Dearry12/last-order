import Foundation

enum AppScreen: String, Codable, Sendable {
    case preparation
    case tacticalBattle = "tactical_battle"
    case memorialArchive = "memorial_archive"
    case eventCard = "event_card"
    case runSummary = "run_summary"
}

enum TurnPhase: String, Codable, CaseIterable, Sendable {
    case enemyIntent = "enemy_intent"
    case commanderOrder = "commander_order"
    case playerTurn = "player_turn"
    case environmentResolution = "environment_resolution"
    case enemyExecution = "enemy_execution"
    case waveEvaluation = "wave_evaluation"

    var next: TurnPhase {
        switch self {
        case .enemyIntent: return .commanderOrder
        case .commanderOrder: return .playerTurn
        case .playerTurn: return .environmentResolution
        case .environmentResolution: return .enemyExecution
        case .enemyExecution: return .waveEvaluation
        case .waveEvaluation: return .enemyIntent
        }
    }

    var displayName: String {
        switch self {
        case .enemyIntent: return "Niat Musuh"
        case .commanderOrder: return "Perintah Komandan"
        case .playerTurn: return "Giliran Pasukan"
        case .environmentResolution: return "Resolusi Lingkungan"
        case .enemyExecution: return "Eksekusi Musuh"
        case .waveEvaluation: return "Evaluasi Gelombang"
        }
    }
}

enum RunStatus: String, Codable, Sendable {
    case inProgress = "in_progress"
    case victory
    case defeat
}

struct AppContext: Codable, Equatable, Sendable {
    var activeScreen: AppScreen
    var battleMode: BattleMode
    var turnPhase: TurnPhase
    var turnNumber: Int
    var waveOrFloor: Int
    var runNumber: Int
    var runStatus: RunStatus
}

struct Resources: Codable, Equatable, Sendable {
    var coins: Int
    var iron: Int
    var fiber: Int
    var towerCore: Int
}

struct FacilityLevels: Codable, Equatable, Sendable {
    var gateAndWall: Int
    var barracks: Int
    var trainingGround: Int
    var fieldHospital: Int
    var recruitmentAndMemorial: Int

    static let initial = FacilityLevels(
        gateAndWall: 1,
        barracks: 1,
        trainingGround: 1,
        fieldHospital: 1,
        recruitmentAndMemorial: 1
    )

    var maxGateHp: Int {
        switch gateAndWall {
        case 1: return 10
        case 2: return 12
        default: return 14
        }
    }

    var trapsPerWave: Int {
        gateAndWall >= 2 ? 2 : 1
    }

    var barracksCapacity: Int {
        switch barracks {
        case 1: return 6
        case 2: return 7
        default: return 8
        }
    }
}

struct PityCounters: Codable, Equatable, Sendable {
    var sinceThreeStarOrHigher: Int
    var threeStarGuaranteeAt: Int
    var sinceFourStar: Int
    var fourStarGuaranteeAt: Int

    static func initial(recruitmentLevel: Int = 1) -> PityCounters {
        let initialBoost = recruitmentLevel >= 3 ? 1 : 0
        return PityCounters(
            sinceThreeStarOrHigher: initialBoost,
            threeStarGuaranteeAt: GameConstants.Recruitment.pityThreeStarAt,
            sinceFourStar: initialBoost,
            fourStarGuaranteeAt: GameConstants.Recruitment.pityFourStarAt
        )
    }
}

struct CommanderCharges: Codable, Equatable, Sendable {
    var remaining: Int
    var maxPerTurn: Int

    static let standard = CommanderCharges(remaining: 1, maxPerTurn: 1)
}

struct FortressState: Codable, Equatable, Sendable {
    var gateHp: Int
    var gateMaxHp: Int
    var resources: Resources
    var facilities: FacilityLevels
    var pityCounters: PityCounters
    var commanderCharges: CommanderCharges
    var firstGateHitReducedThisWave: Bool?
    var completedRunsCount: Int?
}

struct UndoBuffer: Codable, Equatable, Sendable {
    var canUndoMove: Bool
    var actionCommitted: Bool
    var unitId: String?
    var originTile: GridCoord?
    var originFacing: Facing?

    static let empty = UndoBuffer(
        canUndoMove: false,
        actionCommitted: false,
        unitId: nil,
        originTile: nil,
        originFacing: nil
    )
}

struct ActiveBattleState: Codable, Equatable, Sendable {
    var gridRef: String
    var selectedUnitId: String?
    var grid: BattleGrid
    var enemies: [Enemy]
    var lockedIntents: [LockedIntent]
    var pendingPreviewTarget: PendingPreviewTarget?
}

struct DeviceSettings: Codable, Equatable, Sendable {
    var orientationMode: String
    var highContrastBorders: Bool
    var fpsCap: Int
    var hapticsEnabled: Bool

    static let `default` = DeviceSettings(
        orientationMode: "landscape",
        highContrastBorders: true,
        fpsCap: 60,
        hapticsEnabled: true
    )
}

struct AutoSaveSnapshot: Codable, Equatable, Sendable {
    var schemaVersion: String
    var saveId: String
    var savedAt: String
    var commitSequence: Int
    var checksum: String
    var rngState: RNGState
    var appContext: AppContext
    var fortressState: FortressState
    var undoBuffer: UndoBuffer
    var activeBattle: ActiveBattleState?
    var expeditionSatchel: ExpeditionSatchel
    var roster: [Unit]
    var equipment: [EquipmentItem]
    var memorialArchive: [MemorialEntry]
    var pendingEventCard: EventCardInstance?
    var deviceSettings: DeviceSettings
}
