import Foundation

struct UnitClassTemplate: Sendable {
    let classId: UnitClassId
    let displayName: String
    let roleSummary: String
    let primaryActionName: String
    let primaryActionDescription: String
    let moveRange: Int
    let attackRangeMin: Int
    let attackRangeMax: Int
    let attackPattern: AttackPattern
    let canSplitMove: Bool
    /// Indeks 1..4 sesuai bintang unit.
    let starStats: [Int: (hp: Int, atk: Int, def: Int)]

    func makeBaseStats(stars: Int) -> UnitStats {
        let clamped = min(max(stars, 1), 4)
        let s = starStats[clamped] ?? starStats[1]!
        return UnitStats(
            hp: s.hp,
            maxHp: s.hp,
            attack: s.atk,
            defense: s.def,
            moveRange: moveRange,
            attackRangeMin: attackRangeMin,
            attackRangeMax: attackRangeMax,
            attackPattern: attackPattern
        )
    }
}

enum UnitCatalog {
    static let classes: [UnitClassId: UnitClassTemplate] = [
        .shieldGuard: UnitClassTemplate(
            classId: .shieldGuard,
            displayName: "Penjaga Perisai",
            roleSummary: "Pelindung garis depan",
            primaryActionName: "Hantam Perisai",
            primaryActionDescription: "Serang 1 petak dan dorong mundur 1 petak untuk memicu benturan.",
            moveRange: 2,
            attackRangeMin: 1,
            attackRangeMax: 1,
            attackPattern: .meleePush,
            canSplitMove: false,
            starStats: [
                1: (7, 2, 2),
                2: (8, 2, 2),
                3: (10, 3, 3),
                4: (12, 3, 3)
            ]
        ),
        .lineLancer: UnitClassTemplate(
            classId: .lineLancer,
            displayName: "Tombak Barisan",
            roleSummary: "Infanteri penahan jalur",
            primaryActionName: "Tusuk Penahan",
            primaryActionDescription: "Serang hingga 2 petak lurus; target berjarak 1 petak terdorong mundur 1 petak.",
            moveRange: 3,
            attackRangeMin: 1,
            attackRangeMax: 2,
            attackPattern: .spearLine,
            canSplitMove: false,
            starStats: [
                1: (6, 3, 1),
                2: (7, 3, 1),
                3: (9, 4, 2),
                4: (10, 4, 2)
            ]
        ),
        .sharpshooter: UnitClassTemplate(
            classId: .sharpshooter,
            displayName: "Penembak Jitu",
            roleSummary: "Serangan jarak jauh tembok",
            primaryActionName: "Tembakan Mengunci",
            primaryActionDescription: "Butuh jalur pandang bersih; di atas Tembok jangkauan menjadi 2–5 petak.",
            moveRange: 3,
            attackRangeMin: 2,
            attackRangeMax: 4,
            attackPattern: .rangedLock,
            canSplitMove: false,
            starStats: [
                1: (4, 4, 0),
                2: (5, 4, 0),
                3: (6, 5, 1),
                4: (7, 5, 1)
            ]
        ),
        .shadowScout: UnitClassTemplate(
            classId: .shadowScout,
            displayName: "Pengintai Bayangan",
            roleSummary: "Manuver samping & penyelamatan",
            primaryActionName: "Tebasan Menyelinap",
            primaryActionDescription: "Pecah langkah gerak sebelum dan sesudah menyerang.",
            moveRange: 4,
            attackRangeMin: 1,
            attackRangeMax: 1,
            attackPattern: .skirmishSplit,
            canSplitMove: true,
            starStats: [
                1: (5, 3, 1),
                2: (6, 3, 1),
                3: (7, 4, 1),
                4: (8, 4, 2)
            ]
        ),
        .fieldMedic: UnitClassTemplate(
            classId: .fieldMedic,
            displayName: "Perawat Lapangan",
            roleSummary: "Pemulihan & penggeser arah",
            primaryActionName: "Pertolongan Darurat",
            primaryActionDescription: "Pulihkan 2 nyawa (1–2 petak) atau bangkitkan sekarat; serangan lemah menggeser musuh ke samping.",
            moveRange: 3,
            attackRangeMin: 1,
            attackRangeMax: 2,
            attackPattern: .healOrNudge,
            canSplitMove: false,
            starStats: [
                1: (5, 2, 1),
                2: (6, 2, 1),
                3: (7, 3, 1),
                4: (8, 3, 2)
            ]
        )
    ]

    static let positiveTraits: [PositiveTrait] = PositiveTrait.allCases
    static let flawTraits: [FlawTrait] = FlawTrait.allCases

    static let recruitNames: [String] = [
        "Sera", "Raka", "Darma", "Kira", "Bima", "Tala",
        "Nara", "Vero", "Jaka", "Lina", "Hadi", "Mila",
        "Ardi", "Sora", "Wira", "Pia", "Reno", "Dina",
        "Gema", "Yuna", "Bara", "Citra", "Fajar", "Hana"
    ]

    static func template(for classId: UnitClassId) -> UnitClassTemplate {
        classes[classId]!
    }
}
