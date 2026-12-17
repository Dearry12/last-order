import Foundation

enum EquipmentRarity: String, Codable, Sendable {
    case common
    case rare
    case elite

    var sellValue: Int {
        switch self {
        case .common: return 15
        case .rare: return 35
        case .elite: return 60
        }
    }
}

enum EquipmentSlot: String, Codable, Sendable {
    case weaponOrTool = "weapon_or_tool"
    case armorOrCharm = "armor_or_charm"
}

struct EquipmentModifiers: Codable, Equatable, Sendable {
    var attack: Int
    var attackAtRange2: Int?
    var attackIfUnmoved: Int?
    var backstabFlatDamage: Int?
    var backstabMultiplierOverride: Double?
    var defense: Int
    var defenseFront: Int?
    var defenseMelee: Int?
    var maxHp: Int
    var moveRange: Int
    var collisionDamage: Int
    var pushCollisionTakenDelta: Int?
    var ignoreWallDef: Int?
    var wallCostOverride: Int?

    init(
        attack: Int = 0,
        attackAtRange2: Int? = nil,
        attackIfUnmoved: Int? = nil,
        backstabFlatDamage: Int? = nil,
        backstabMultiplierOverride: Double? = nil,
        defense: Int = 0,
        defenseFront: Int? = nil,
        defenseMelee: Int? = nil,
        maxHp: Int = 0,
        moveRange: Int = 0,
        collisionDamage: Int = 0,
        pushCollisionTakenDelta: Int? = nil,
        ignoreWallDef: Int? = nil,
        wallCostOverride: Int? = nil
    ) {
        self.attack = attack
        self.attackAtRange2 = attackAtRange2
        self.attackIfUnmoved = attackIfUnmoved
        self.backstabFlatDamage = backstabFlatDamage
        self.backstabMultiplierOverride = backstabMultiplierOverride
        self.defense = defense
        self.defenseFront = defenseFront
        self.defenseMelee = defenseMelee
        self.maxHp = maxHp
        self.moveRange = moveRange
        self.collisionDamage = collisionDamage
        self.pushCollisionTakenDelta = pushCollisionTakenDelta
        self.ignoreWallDef = ignoreWallDef
        self.wallCostOverride = wallCostOverride
    }
}

enum EquipmentLocationType: String, Codable, Sendable {
    case storage
    case equipped
    case groundDrop = "ground_drop"
    case expeditionSatchel = "expedition_satchel"
    case lost
}

struct EquipmentLocation: Codable, Equatable, Sendable {
    var type: EquipmentLocationType
    var ownerUnitId: String?
    var tile: GridCoord?
}

struct RelicInfo: Codable, Equatable, Sendable {
    var isRelic: Bool
    var tag: String?
    var previousOwnerId: String?
    var previousOwnerName: String?
    var lostAtWaveOrFloor: String?

    static let none = RelicInfo(
        isRelic: false,
        tag: nil,
        previousOwnerId: nil,
        previousOwnerName: nil,
        lostAtWaveOrFloor: nil
    )
}

struct EquipmentItem: Codable, Equatable, Sendable, Identifiable {
    var itemId: String
    var templateId: String
    var name: String
    var rarity: EquipmentRarity
    var slot: EquipmentSlot
    var allowedClasses: [UnitClassId]
    var sellValue: Int
    var modifiers: EquipmentModifiers
    var specialEffectId: String?
    var location: EquipmentLocation
    var relic: RelicInfo

    var id: String { itemId }
}

struct EquipmentTemplate: Sendable, Equatable {
    let templateId: String
    let name: String
    let rarity: EquipmentRarity
    let slot: EquipmentSlot
    let allowedClasses: [UnitClassId]
    let modifiers: EquipmentModifiers
    let specialEffectId: String?
    let description: String

    func makeItem(itemId: String, location: EquipmentLocation = EquipmentLocation(type: .storage, ownerUnitId: nil, tile: nil)) -> EquipmentItem {
        EquipmentItem(
            itemId: itemId,
            templateId: templateId,
            name: name,
            rarity: rarity,
            slot: slot,
            allowedClasses: allowedClasses,
            sellValue: rarity.sellValue,
            modifiers: modifiers,
            specialEffectId: specialEffectId,
            location: location,
            relic: .none
        )
    }
}
