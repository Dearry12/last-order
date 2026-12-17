import Foundation

// MARK: - Arsip Memorial (7 Kolom)

struct MemorialServiceRecord: Codable, Equatable, Sendable {
    var wavesSurvived: Int
    var floorsCleared: Int
    var toughnessLevelsGained: Int
    var elitesDefeated: Int
}

struct MemorialBond: Codable, Equatable, Sendable {
    var partnerId: String
    var partnerName: String
    var type: BondType
    var formedAt: String
}

enum DeathCauseType: String, Codable, Sendable {
    case downedExecuted = "downed_executed"
    case pitFall = "pit_fall"
    case instantOverkill = "instant_overkill"
    case chaoticEvacAbandoned = "chaotic_evac_abandoned"
    case totalWipe = "total_wipe"
}

struct DeathChronicle: Codable, Equatable, Sendable {
    var runNumber: Int
    var locationType: BattleMode
    var stageLabel: String
    var causeType: DeathCauseType
    var killerArchetypeId: EnemyArchetypeId?
    var summaryText: String
}

struct RecoveredGearEntry: Codable, Equatable, Sendable {
    var itemId: String
    var name: String
    var relicLabel: String
}

struct LostGearEntry: Codable, Equatable, Sendable {
    var itemId: String
    var name: String
}

struct MemorialGearSummary: Codable, Equatable, Sendable {
    var recoveredItems: [RecoveredGearEntry]
    var lostItems: [LostGearEntry]
}

struct MemorialLegacy: Codable, Equatable, Sendable {
    var coins: Int
    var fiber: Int
    var claimedForNextRun: Bool
}

struct MemorialEntry: Codable, Equatable, Sendable, Identifiable {
    var archiveCode: String
    var unitId: String
    var name: String
    var classId: UnitClassId
    var initialStars: Int
    var traits: UnitTraits
    var serviceRecord: MemorialServiceRecord
    var lastBond: MemorialBond?
    var deathChronicle: DeathChronicle
    var gearSummary: MemorialGearSummary
    var legacy: MemorialLegacy
    var epitaph: String

    var id: String { archiveCode }
}

// MARK: - Kartu Kejadian Singkat

enum EventEffectOperation: String, Codable, Sendable {
    case set
    case add
    case subtract
}

enum EventTone: String, Codable, Sendable {
    case positive
    case warning
    case danger
    case neutral
}

struct EventEffect: Codable, Equatable, Sendable {
    var target: String
    var stat: String
    var operation: EventEffectOperation
    var value: Int
    var tone: EventTone
}

struct EventCardConditions: Codable, Equatable, Sendable {
    var requireRecentMemorial: Bool
    var requireBondType: BondType?
    var minWaveOrFloor: Int
    var cooldownRuns: Int
}

struct EventChoice: Codable, Equatable, Sendable, Identifiable {
    var choiceId: String
    var label: String
    var effects: [EventEffect]

    var id: String { choiceId }
}

struct EventCardInstance: Codable, Equatable, Sendable, Identifiable {
    var eventId: String
    var title: String
    var triggerBadge: String
    var conditions: EventCardConditions
    var featuredUnitSlots: [String]
    var narrativeText: String
    var choices: [EventChoice]

    var id: String { eventId }
}

// MARK: - Kantong Ekspedisi

struct LootBundle: Codable, Equatable, Sendable {
    var coins: Int
    var iron: Int
    var fiber: Int
    var towerCore: Int
    var equipmentIds: [String]

    static let empty = LootBundle(coins: 0, iron: 0, fiber: 0, towerCore: 0, equipmentIds: [])
}

struct PlannedRetreatPreview: Codable, Equatable, Sendable {
    var available: Bool
    var coinsKept: Int
    var ironKept: Int
    var fiberKept: Int
    var towerCoreKept: Int
}

struct ControlledEvacPreview: Codable, Equatable, Sendable {
    var available: Bool
    var requiresExitTile: Bool
    var hasDownedUnit: Bool
    var exitFeeCoins: Int
    var coinsKept: Int
    var ironKept: Int
    var fiberKept: Int
    var towerCoreKept: Int
}

struct ChaoticEvacPreview: Codable, Equatable, Sendable {
    var available: Bool
    var coinsKept: Int
    var ironKept: Int
    var fiberKept: Int
    var towerCoreKept: Int
    var abandonedUnitIds: [String]
}

struct RetreatPreview: Codable, Equatable, Sendable {
    var plannedRetreat: PlannedRetreatPreview
    var controlledEvac: ControlledEvacPreview
    var chaoticEvac: ChaoticEvacPreview
}

struct ExpeditionSatchel: Codable, Equatable, Sendable {
    var isActive: Bool
    var deployedUnitIds: [String]
    var maxFloorTarget: Int
    var currentFloor: Int
    var highestClearedFloor: Int
    var checkpointUnlocked: Bool
    var floorInProgress: Bool
    var securedLoot: LootBundle
    var pendingFloorLoot: LootBundle
    var retreatPreview: RetreatPreview?

    static let inactive = ExpeditionSatchel(
        isActive: false,
        deployedUnitIds: [],
        maxFloorTarget: GameConstants.Combat.totalExpeditionFloors,
        currentFloor: 0,
        highestClearedFloor: 0,
        checkpointUnlocked: false,
        floorInProgress: false,
        securedLoot: .empty,
        pendingFloorLoot: .empty,
        retreatPreview: nil
    )
}
