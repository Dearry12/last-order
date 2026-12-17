import Foundation

enum EnemyArchetypeId: String, Codable, CaseIterable, Sendable {
    // 6 Musuh Dasar
    case lineCrawler = "line_crawler"
    case woodenRammer = "wooden_rammer"
    case darkArcher = "dark_archer"
    case emberBearer = "ember_bearer"
    case swiftRaider = "swift_raider"
    case rubbleSapper = "rubble_sapper"

    // 4 Musuh Elit
    case ironKnight = "iron_knight"
    case stoneCatapult = "stone_catapult"
    case chainHunter = "chain_hunter"
    case batteringGiant = "battering_giant"

    var isElite: Bool {
        switch self {
        case .ironKnight, .stoneCatapult, .chainHunter, .batteringGiant:
            return true
        default:
            return false
        }
    }
}

enum EnemyTier: String, Codable, Sendable {
    case basic
    case elite
}

struct EnemyStats: Codable, Equatable, Sendable {
    var hp: Int
    var maxHp: Int
    var attack: Int
    var defense: Int
    var moveRange: Int
    var attackRangeMin: Int
    var attackRangeMax: Int
    var gateDamage: Int
}

struct EnemyProperties: Codable, Equatable, Sendable {
    var immuneFrontPush: Bool
    var shakenTurnsLeft: Int
    var markedByCommander: Bool
    var pushDisabledThisTurn: Bool
    var rootedTurnsLeft: Int?

    init(
        immuneFrontPush: Bool = false,
        shakenTurnsLeft: Int = 0,
        markedByCommander: Bool = false,
        pushDisabledThisTurn: Bool = false,
        rootedTurnsLeft: Int? = 0
    ) {
        self.immuneFrontPush = immuneFrontPush
        self.shakenTurnsLeft = shakenTurnsLeft
        self.markedByCommander = markedByCommander
        self.pushDisabledThisTurn = pushDisabledThisTurn
        self.rootedTurnsLeft = rootedTurnsLeft
    }
}

struct Enemy: Codable, Equatable, Sendable, Identifiable {
    var enemyId: String
    var archetypeId: EnemyArchetypeId
    var tier: EnemyTier
    var isGiant: Bool
    var name: String
    var position: GridCoord
    var facing: Facing
    var stats: EnemyStats
    var properties: EnemyProperties
    var intentId: String?

    var id: String { enemyId }
    var isAlive: Bool { stats.hp > 0 }
}

enum IntentLockType: String, Codable, Sendable {
    case relativeArea = "relative_area"
    case fixedLine = "fixed_line"
    case absoluteTile = "absolute_tile"
}

enum IntentPriorityRule: String, Codable, Sendable {
    case lethalOrGate = "lethal_or_gate"
    case classSpecial = "class_special"
    case modeObjective = "mode_objective"
    case hazardFallback = "hazard_fallback"
}

enum IntentActionKind: String, Codable, Sendable {
    case meleeStrike = "melee_strike"
    case meleePush = "melee_push"
    case meleeSweep = "melee_sweep"
    case rangedProjectile = "ranged_projectile"
    case lobbedFire = "lobbed_fire"
    case lobbedAoe = "lobbed_aoe"
    case chainPull = "chain_pull"
    case giantSlam = "giant_slam"
    case sabotage = "sabotage"
    case gateAssault = "gate_assault"
}

struct RelativeOffset: Codable, Equatable, Sendable {
    var dx: Int
    var dy: Int
}

struct LineDirection: Codable, Equatable, Sendable {
    var dx: Int
    var dy: Int
    var maxSteps: Int
}

struct TerrainCreationSpec: Codable, Equatable, Sendable {
    var terrain: TerrainType
    var durationTurns: Int
    var damagePerTurn: Int
}

struct LockedIntent: Codable, Equatable, Sendable, Identifiable {
    var intentId: String
    var enemyId: String
    var lockType: IntentLockType
    var priorityRule: IntentPriorityRule
    var actionKind: IntentActionKind
    var originSnapshot: GridCoord
    var facing: Facing
    var relativeOffsets: [RelativeOffset]
    var lineDirection: LineDirection?
    var absoluteTiles: [GridCoord]
    var estimatedDamage: Int
    var pushVector: RelativeOffset?
    var createsTerrain: TerrainCreationSpec?
    var cancelled: Bool

    var id: String { intentId }
}
