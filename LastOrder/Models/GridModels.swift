import Foundation

/// Koordinat ortogonal 0-indeks: x=0 kolom paling kiri (gerbang), y=0 baris paling atas.
struct GridCoord: Codable, Hashable, Equatable, Sendable {
    var x: Int
    var y: Int

    init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }

    func offset(dx: Int, dy: Int) -> GridCoord {
        GridCoord(x: x + dx, y: y + dy)
    }

    func manhattanDistance(to other: GridCoord) -> Int {
        abs(x - other.x) + abs(y - other.y)
    }

    var isOrthogonalUnitVector: Bool {
        abs(x) + abs(y) == 1
    }
}

enum Facing: String, Codable, CaseIterable, Sendable {
    case north
    case south
    case east
    case west

    var vector: (dx: Int, dy: Int) {
        switch self {
        case .north: return (0, -1)
        case .south: return (0, 1)
        case .east:  return (1, 0)
        case .west:  return (-1, 0)
        }
    }

    var opposite: Facing {
        switch self {
        case .north: return .south
        case .south: return .north
        case .east:  return .west
        case .west:  return .east
        }
    }

    /// Menentukan arah hadap dari satu petak ke petak lain.
    /// Jika diagonal, prioritas mengikuti sumbu dengan selisih jarak terbesar (seri: horizontal).
    static func from(origin: GridCoord, to target: GridCoord, fallback: Facing = .east) -> Facing {
        let dx = target.x - origin.x
        let dy = target.y - origin.y
        if dx == 0 && dy == 0 { return fallback }
        if abs(dx) >= abs(dy) {
            return dx > 0 ? .east : .west
        } else {
            return dy > 0 ? .south : .north
        }
    }
}

enum BattleMode: String, Codable, Sendable {
    case fortressDefense = "fortress_defense"
    case towerExpedition = "tower_expedition"
}

enum GridZone: String, Codable, Sendable {
    case gateCore = "gate_core"
    case wallBackline = "wall_backline"
    case mainCombat = "main_combat"
    case enemySpawn = "enemy_spawn"
    case arena = "arena"
}

enum TerrainType: String, Codable, Sendable {
    case open = "open"
    case gate = "gate"
    case wall = "wall"
    case rubble = "rubble"
    case trap = "trap"
    case pit = "pit"
    case fire = "fire"
    case exit = "exit"
}

struct TileStatusEffect: Codable, Equatable, Sendable {
    var type: String
    var damagePerTurn: Int
    var remainingTurns: Int
    var sourceId: String?
}

struct TrapState: Codable, Equatable, Sendable {
    var armed: Bool
    var damage: Int
    var rootsTarget: Bool
    var triggeredBy: String
}

struct GridTile: Codable, Equatable, Sendable {
    var x: Int
    var y: Int
    var zone: GridZone
    var terrain: TerrainType
    var moveCost: Int
    var passable: Bool
    var blocksLineOfSight: Bool
    var elevation: Int?
    var rangeBonus: Int?
    var rangedDamageReduction: Double?
    var destructible: Bool?
    var structureHp: Int?
    var collisionDamage: Int?
    var instantKillGround: Bool?
    var giantFallDamage: Int?
    var occupantId: String?
    var droppedGearIds: [String]
    var statusEffect: TileStatusEffect?
    var trapState: TrapState?

    var coord: GridCoord { GridCoord(x: x, y: y) }

    init(
        x: Int,
        y: Int,
        zone: GridZone,
        terrain: TerrainType,
        moveCost: Int? = nil,
        passable: Bool? = nil,
        blocksLineOfSight: Bool? = nil,
        elevation: Int? = nil,
        rangeBonus: Int? = nil,
        rangedDamageReduction: Double? = nil,
        destructible: Bool? = nil,
        structureHp: Int? = nil,
        collisionDamage: Int? = nil,
        instantKillGround: Bool? = nil,
        giantFallDamage: Int? = nil,
        occupantId: String? = nil,
        droppedGearIds: [String] = [],
        statusEffect: TileStatusEffect? = nil,
        trapState: TrapState? = nil
    ) {
        self.x = x
        self.y = y
        self.zone = zone
        self.terrain = terrain

        switch terrain {
        case .open, .gate, .exit:
            self.moveCost = moveCost ?? 1
            self.passable = passable ?? true
            self.blocksLineOfSight = blocksLineOfSight ?? false
        case .wall:
            self.moveCost = moveCost ?? 2
            self.passable = passable ?? true
            self.blocksLineOfSight = blocksLineOfSight ?? false
            self.elevation = elevation ?? 1
            self.rangeBonus = rangeBonus ?? 1
            self.rangedDamageReduction = rangedDamageReduction ?? GameConstants.Combat.wallRangedDamageReduction
        case .rubble:
            self.moveCost = moveCost ?? 99
            self.passable = passable ?? false
            self.blocksLineOfSight = blocksLineOfSight ?? true
            self.destructible = destructible ?? true
            self.structureHp = structureHp ?? 2
            self.collisionDamage = collisionDamage ?? GameConstants.Combat.rubbleCollisionDamage
        case .trap:
            self.moveCost = moveCost ?? 1
            self.passable = passable ?? true
            self.blocksLineOfSight = blocksLineOfSight ?? false
            self.trapState = trapState ?? TrapState(armed: true, damage: 2, rootsTarget: true, triggeredBy: "any_enemy")
        case .pit:
            self.moveCost = moveCost ?? 99
            self.passable = passable ?? false
            self.blocksLineOfSight = blocksLineOfSight ?? false
            self.instantKillGround = instantKillGround ?? true
            self.giantFallDamage = giantFallDamage ?? GameConstants.Combat.giantFallDamage
        case .fire:
            self.moveCost = moveCost ?? 1
            self.passable = passable ?? true
            self.blocksLineOfSight = blocksLineOfSight ?? false
            self.statusEffect = statusEffect ?? TileStatusEffect(type: "burn", damagePerTurn: 1, remainingTurns: 2, sourceId: nil)
        }

        if terrain != .wall {
            self.elevation = elevation
            self.rangeBonus = rangeBonus
            self.rangedDamageReduction = rangedDamageReduction
        }
        if terrain != .rubble {
            self.destructible = destructible
            self.structureHp = structureHp
            self.collisionDamage = collisionDamage
        }
        if terrain != .pit {
            self.instantKillGround = instantKillGround
            self.giantFallDamage = giantFallDamage
        }
        if let trapState { self.trapState = trapState }
        if let statusEffect { self.statusEffect = statusEffect }

        self.occupantId = occupantId
        self.droppedGearIds = droppedGearIds
    }
}

struct BattleGrid: Codable, Equatable, Sendable {
    var gridId: String
    var mode: BattleMode
    var cols: Int
    var rows: Int
    var displayRotation: Int
    var tiles: [GridTile]

    init(
        gridId: String,
        mode: BattleMode,
        cols: Int,
        rows: Int,
        displayRotation: Int = 0,
        tiles: [GridTile]
    ) {
        self.gridId = gridId
        self.mode = mode
        self.cols = cols
        self.rows = rows
        self.displayRotation = displayRotation
        self.tiles = tiles
    }

    func isInBounds(_ coord: GridCoord) -> Bool {
        coord.x >= 0 && coord.x < cols && coord.y >= 0 && coord.y < rows
    }

    func tileIndex(at coord: GridCoord) -> Int? {
        guard isInBounds(coord) else { return nil }
        return tiles.firstIndex(where: { $0.x == coord.x && $0.y == coord.y })
    }

    func tile(at coord: GridCoord) -> GridTile? {
        guard let idx = tileIndex(at: coord) else { return nil }
        return tiles[idx]
    }

    mutating func updateTile(at coord: GridCoord, _ mutate: (inout GridTile) -> Void) {
        guard let idx = tileIndex(at: coord) else { return }
        mutate(&tiles[idx])
    }

    mutating func setOccupant(_ id: String?, at coord: GridCoord) {
        updateTile(at: coord) { $0.occupantId = id }
    }

    mutating func clearOccupant(_ id: String) {
        for i in tiles.indices where tiles[i].occupantId == id {
            tiles[i].occupantId = nil
        }
    }
}

enum PendingPreviewKind: String, Codable, Sendable {
    case move
    case attack
    case heal
    case commanderOrder = "commander_order"
}

struct PendingPreviewTarget: Codable, Equatable, Sendable {
    var kind: PendingPreviewKind
    var actorId: String
    var targetCoord: GridCoord
    var targetId: String?
    var commanderOrderType: CommanderOrderType?
    var swapPartnerId: String?
    var previewDamage: Int?
    var previewCollisionDamage: Int?
}

enum CommanderOrderType: String, Codable, CaseIterable, Sendable {
    case swapPosition = "swap_position"
    case emergencyShield = "emergency_shield"
    case triggerTrap = "trigger_trap"
    case markPriority = "mark_priority"

    var displayName: String {
        switch self {
        case .swapPosition: return "Tukar Posisi"
        case .emergencyShield: return "Perisai Darurat"
        case .triggerTrap: return "Picu Perangkap"
        case .markPriority: return "Tandai Prioritas"
        }
    }
}
