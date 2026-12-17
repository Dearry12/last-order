import Foundation

struct EnemyTemplate: Sendable {
    let archetypeId: EnemyArchetypeId
    let name: String
    let tier: EnemyTier
    let isGiant: Bool
    let hp: Int
    let attack: Int
    let defense: Int
    let moveRange: Int
    let attackRangeMin: Int
    let attackRangeMax: Int
    let gateDamage: Int
    let immuneFrontPush: Bool
    let defaultLockType: IntentLockType
    let defaultActionKind: IntentActionKind
    let description: String

    func makeEnemy(enemyId: String, position: GridCoord, facing: Facing = .west) -> Enemy {
        Enemy(
            enemyId: enemyId,
            archetypeId: archetypeId,
            tier: tier,
            isGiant: isGiant,
            name: name,
            position: position,
            facing: facing,
            stats: EnemyStats(
                hp: hp,
                maxHp: hp,
                attack: attack,
                defense: defense,
                moveRange: moveRange,
                attackRangeMin: attackRangeMin,
                attackRangeMax: attackRangeMax,
                gateDamage: gateDamage
            ),
            properties: EnemyProperties(
                immuneFrontPush: immuneFrontPush,
                shakenTurnsLeft: 0,
                markedByCommander: false,
                pushDisabledThisTurn: false,
                rootedTurnsLeft: 0
            ),
            intentId: nil
        )
    }
}

enum EnemyCatalog {
    static let all: [EnemyArchetypeId: EnemyTemplate] = [
        // 6 Musuh Dasar
        .lineCrawler: EnemyTemplate(
            archetypeId: .lineCrawler,
            name: "Perayap Barisan",
            tier: .basic,
            isGiant: false,
            hp: 4, attack: 2, defense: 0, moveRange: 3,
            attackRangeMin: 1, attackRangeMax: 1, gateDamage: 1,
            immuneFrontPush: false,
            defaultLockType: .relativeArea,
            defaultActionKind: .meleeStrike,
            description: "Jarak dekat jumlah banyak."
        ),
        .woodenRammer: EnemyTemplate(
            archetypeId: .woodenRammer,
            name: "Penggedor Kayu",
            tier: .basic,
            isGiant: false,
            hp: 6, attack: 3, defense: 1, moveRange: 2,
            attackRangeMin: 1, attackRangeMax: 1, gateDamage: 2,
            immuneFrontPush: false,
            defaultLockType: .relativeArea,
            defaultActionKind: .meleePush,
            description: "Mendorong mundur 1 petak untuk memecah formasi."
        ),
        .darkArcher: EnemyTemplate(
            archetypeId: .darkArcher,
            name: "Pemanah Gelap",
            tier: .basic,
            isGiant: false,
            hp: 3, attack: 3, defense: 0, moveRange: 2,
            attackRangeMin: 2, attackRangeMax: 4, gateDamage: 1,
            immuneFrontPush: false,
            defaultLockType: .fixedLine,
            defaultActionKind: .rangedProjectile,
            description: "Butuh garis pandang bersih."
        ),
        .emberBearer: EnemyTemplate(
            archetypeId: .emberBearer,
            name: "Pembawa Bara",
            tier: .basic,
            isGiant: false,
            hp: 4, attack: 2, defense: 0, moveRange: 2,
            attackRangeMin: 2, attackRangeMax: 3, gateDamage: 1,
            immuneFrontPush: false,
            defaultLockType: .absoluteTile,
            defaultActionKind: .lobbedFire,
            description: "Meninggalkan Zona Api selama 2 putaran."
        ),
        .swiftRaider: EnemyTemplate(
            archetypeId: .swiftRaider,
            name: "Penyerbu Cepat",
            tier: .basic,
            isGiant: false,
            hp: 4, attack: 3, defense: 0, moveRange: 4,
            attackRangeMin: 1, attackRangeMax: 1, gateDamage: 1,
            immuneFrontPush: false,
            defaultLockType: .relativeArea,
            defaultActionKind: .meleeStrike,
            description: "Mengincar samping/belakang unit DEF terendah."
        ),
        .rubbleSapper: EnemyTemplate(
            archetypeId: .rubbleSapper,
            name: "Penggali Puing",
            tier: .basic,
            isGiant: false,
            hp: 5, attack: 2, defense: 1, moveRange: 2,
            attackRangeMin: 1, attackRangeMax: 1, gateDamage: 2,
            immuneFrontPush: false,
            defaultLockType: .relativeArea,
            defaultActionKind: .sabotage,
            description: "Menghancurkan puing rapuh dan menjinakkan perangkap."
        ),

        // 4 Musuh Elit
        .ironKnight: EnemyTemplate(
            archetypeId: .ironKnight,
            name: "Ksatria Besi",
            tier: .elite,
            isGiant: false,
            hp: 11, attack: 4, defense: 2, moveRange: 2,
            attackRangeMin: 1, attackRangeMax: 1, gateDamage: 2,
            immuneFrontPush: true,
            defaultLockType: .relativeArea,
            defaultActionKind: .meleeSweep,
            description: "Tebasan 3 petak vertikal depan; kebal dorongan depan kecuali ditandai/goyah."
        ),
        .stoneCatapult: EnemyTemplate(
            archetypeId: .stoneCatapult,
            name: "Pelontar Batu",
            tier: .elite,
            isGiant: false,
            hp: 9, attack: 4, defense: 1, moveRange: 1,
            attackRangeMin: 3, attackRangeMax: 5, gateDamage: 3,
            immuneFrontPush: false,
            defaultLockType: .absoluteTile,
            defaultActionKind: .lobbedAoe,
            description: "Area tanda tambah 5 petak; mampu menghantam Tembok dan Kolom 1."
        ),
        .chainHunter: EnemyTemplate(
            archetypeId: .chainHunter,
            name: "Pemburu Rantai",
            tier: .elite,
            isGiant: false,
            hp: 10, attack: 3, defense: 1, moveRange: 3,
            attackRangeMin: 2, attackRangeMax: 3, gateDamage: 2,
            immuneFrontPush: false,
            defaultLockType: .fixedLine,
            defaultActionKind: .chainPull,
            description: "Menarik target 2 petak ke arahnya."
        ),
        .batteringGiant: EnemyTemplate(
            archetypeId: .batteringGiant,
            name: "Raksasa Pendobrak",
            tier: .elite,
            isGiant: true,
            hp: 14, attack: 5, defense: 2, moveRange: 2,
            attackRangeMin: 1, attackRangeMax: 1, gateDamage: 3,
            immuneFrontPush: true,
            defaultLockType: .relativeArea,
            defaultActionKind: .giantSlam,
            description: "Raksasa; kebal dorongan tunggal, hantaman mendorong radius 1 petak."
        )
    ]

    static func template(for id: EnemyArchetypeId) -> EnemyTemplate {
        all[id]!
    }
}
