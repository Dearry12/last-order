import Foundation

enum UnitClassId: String, Codable, CaseIterable, Sendable {
    case shieldGuard = "shield_guard"
    case lineLancer = "line_lancer"
    case sharpshooter = "sharpshooter"
    case shadowScout = "shadow_scout"
    case fieldMedic = "field_medic"

    var displayName: String {
        switch self {
        case .shieldGuard: return "Penjaga Perisai"
        case .lineLancer: return "Tombak Barisan"
        case .sharpshooter: return "Penembak Jitu"
        case .shadowScout: return "Pengintai Bayangan"
        case .fieldMedic: return "Perawat Lapangan"
        }
    }

    var isFrontline: Bool {
        switch self {
        case .shieldGuard, .lineLancer: return true
        default: return false
        }
    }

    var isRangedOrSupport: Bool {
        !isFrontline
    }
}

enum UnitState: String, Codable, Sendable {
    case active
    case resting
    case dead
    case dismissed
}

enum AttackPattern: String, Codable, Sendable {
    case meleePush = "melee_push"
    case spearLine = "spear_line"
    case rangedLock = "ranged_lock"
    case skirmishSplit = "skirmish_split"
    case healOrNudge = "heal_or_nudge"
}

/// Menyimpan statistik DASAR kelas unit. Bonus pertumbuhan & perlengkapan
/// diterapkan hanya saat perhitungan tempur agar tidak terjadi double counting.
struct UnitStats: Codable, Equatable, Sendable {
    var hp: Int
    var maxHp: Int
    var attack: Int
    var defense: Int
    var moveRange: Int
    var attackRangeMin: Int
    var attackRangeMax: Int
    var attackPattern: AttackPattern
}

struct UnitGrowth: Codable, Equatable, Sendable {
    var toughnessSpent: Int
    var toughnessMax: Int
    var toughnessProgress: Double
    var bonusHp: Int
    var bonusAttack: Int
    var bonusDefense: Int
    var elitesDefeated: Int
    var survivedDownedCount: Int

    init(
        toughnessSpent: Int = 0,
        toughnessMax: Int,
        toughnessProgress: Double = 0.0,
        bonusHp: Int = 0,
        bonusAttack: Int = 0,
        bonusDefense: Int = 0,
        elitesDefeated: Int = 0,
        survivedDownedCount: Int = 0
    ) {
        self.toughnessSpent = toughnessSpent
        self.toughnessMax = toughnessMax
        self.toughnessProgress = toughnessProgress
        self.bonusHp = bonusHp
        self.bonusAttack = bonusAttack
        self.bonusDefense = bonusDefense
        self.elitesDefeated = elitesDefeated
        self.survivedDownedCount = survivedDownedCount
    }
}

enum PositiveTrait: String, Codable, CaseIterable, Sendable {
    case calmUnderPressure = "calm_under_pressure"
    case ironHands = "iron_hands"
    case lightFooted = "light_footed"
    case guardianInstinct = "guardian_instinct"
    case highDiscipline = "high_discipline"
    case patientMarksman = "patient_marksman"

    var displayName: String {
        switch self {
        case .calmUnderPressure: return "Tenang di Tekanan"
        case .ironHands: return "Tangan Besi"
        case .lightFooted: return "Kaki Ringan"
        case .guardianInstinct: return "Naluri Penjaga"
        case .highDiscipline: return "Disiplin Tinggi"
        case .patientMarksman: return "Juru Bidik Sabar"
        }
    }

    var effectSummary: String {
        switch self {
        case .calmUnderPressure: return "Kebal goyah saat rekan bersebelahan gugur"
        case .ironHands: return "+1 kerusakan benturan tetap saat mendorong"
        case .lightFooted: return "Biaya naik Tembok hanya 1 gerak"
        case .guardianInstinct: return "+1 Pertahanan bila berjarak 1 petak dari rekan sekarat"
        case .highDiscipline: return "Menunda tumpukan kelelahan 1 sesi tambahan"
        case .patientMarksman: return "Pengali samping naik ke 1,20 bila tidak berpindah"
        }
    }
}

enum FlawTrait: String, Codable, CaseIterable, Sendable {
    case arrogant = "arrogant"
    case coward = "coward"
    case stubborn = "stubborn"
    case reckless = "reckless"
    case vengeful = "vengeful"
    case quickFatigue = "quick_fatigue"

    var displayName: String {
        switch self {
        case .arrogant: return "Sombong"
        case .coward: return "Pengecut"
        case .stubborn: return "Keras Kepala"
        case .reckless: return "Ceroboh"
        case .vengeful: return "Pendendam"
        case .quickFatigue: return "Cepat Lelah"
        }
    }

    var effectSummary: String {
        switch self {
        case .arrogant: return "Kehilangan bonus sinergi bila bersebelahan dengan unit berpangkat lebih rendah"
        case .coward: return "Langsung goyah 1 putaran saat nyawa di bawah separuh"
        case .stubborn: return "Menolak Tukar Posisi komandan kecuali saat sekarat"
        case .reckless: return "Menerima +1 kerusakan benturan saat terdorong"
        case .vengeful: return "Pengali kerusakan 0,90 bila menyerang selain penyerang terakhir"
        case .quickFatigue: return "Menumpuk kelelahan 1 sesi lebih cepat di garis depan"
        }
    }
}

struct UnitTraits: Codable, Equatable, Sendable {
    var positive: PositiveTrait
    var flaw: FlawTrait
}

enum BondType: String, Codable, Sendable {
    case bloodDebt = "blood_debt"
    case rivalry = "rivalry"

    var displayName: String {
        switch self {
        case .bloodDebt: return "Hutang Nyawa"
        case .rivalry: return "Rivalitas"
        }
    }
}

struct UnitBond: Codable, Equatable, Sendable {
    var partnerId: String
    var partnerName: String
    var type: BondType
    var partnerAlive: Bool
    var formedAtWave: Int
}

struct UnitEquipmentSlots: Codable, Equatable, Sendable {
    var weaponOrToolId: String?
    var armorOrCharmId: String?
}

struct UnitStatus: Codable, Equatable, Sendable {
    var isDowned: Bool
    var downedTurnsLeft: Int
    var shakenTurnsLeft: Int
    var fatigueStacks: Int
    var shieldStacks: Int
    var canSplitMove: Bool
    var hasMoved: Bool
    var hasActed: Bool
    var lastAttackerEnemyId: String?
    var relicImmunityAvailable: Bool

    init(
        isDowned: Bool = false,
        downedTurnsLeft: Int = 0,
        shakenTurnsLeft: Int = 0,
        fatigueStacks: Int = 0,
        shieldStacks: Int = 0,
        canSplitMove: Bool = false,
        hasMoved: Bool = false,
        hasActed: Bool = false,
        lastAttackerEnemyId: String? = nil,
        relicImmunityAvailable: Bool = false
    ) {
        self.isDowned = isDowned
        self.downedTurnsLeft = downedTurnsLeft
        self.shakenTurnsLeft = shakenTurnsLeft
        self.fatigueStacks = fatigueStacks
        self.shieldStacks = shieldStacks
        self.canSplitMove = canSplitMove
        self.hasMoved = hasMoved
        self.hasActed = hasActed
        self.lastAttackerEnemyId = lastAttackerEnemyId
        self.relicImmunityAvailable = relicImmunityAvailable
    }
}

struct ServiceRecord: Codable, Equatable, Sendable {
    var wavesSurvived: Int
    var floorsCleared: Int

    init(wavesSurvived: Int = 0, floorsCleared: Int = 0) {
        self.wavesSurvived = wavesSurvived
        self.floorsCleared = floorsCleared
    }
}

struct Unit: Codable, Equatable, Sendable, Identifiable {
    var unitId: String
    var name: String
    var classId: UnitClassId
    var stars: Int
    var state: UnitState
    var position: GridCoord
    var facing: Facing
    var stats: UnitStats
    var growth: UnitGrowth
    var traits: UnitTraits
    var bonds: [UnitBond]
    var equipment: UnitEquipmentSlots
    var status: UnitStatus
    var serviceRecord: ServiceRecord

    var id: String { unitId }

    var isAlive: Bool {
        state != .dead && state != .dismissed
    }

    var isActiveInBattle: Bool {
        state == .active && !status.isDowned
    }
}
