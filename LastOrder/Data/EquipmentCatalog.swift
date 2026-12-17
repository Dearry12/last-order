import Foundation

enum EquipmentCatalog {
    static let allClasses = UnitClassId.allCases

    // MARK: - Perlengkapan Awal (9 item)
    static let starters: [EquipmentTemplate] = [
        EquipmentTemplate(
            templateId: "short_iron_sword",
            name: "Pedang Pendek Besi",
            rarity: .common,
            slot: .weaponOrTool,
            allowedClasses: [.shieldGuard, .lineLancer, .shadowScout],
            modifiers: EquipmentModifiers(attack: 1),
            specialEffectId: nil,
            description: "+1 ATK (jarak dekat)."
        ),
        EquipmentTemplate(
            templateId: "iron_laced_spear",
            name: "Tombak Kayu Berlapis",
            rarity: .common,
            slot: .weaponOrTool,
            allowedClasses: [.lineLancer],
            modifiers: EquipmentModifiers(attackAtRange2: 1),
            specialEffectId: nil,
            description: "+1 ATK dari jarak 2 petak."
        ),
        EquipmentTemplate(
            templateId: "tense_training_bow",
            name: "Busur Latih Tegang",
            rarity: .common,
            slot: .weaponOrTool,
            allowedClasses: [.sharpshooter],
            modifiers: EquipmentModifiers(attackIfUnmoved: 1),
            specialEffectId: nil,
            description: "+1 ATK bila tidak berpindah petak."
        ),
        EquipmentTemplate(
            templateId: "light_dagger",
            name: "Belati Ringan",
            rarity: .common,
            slot: .weaponOrTool,
            allowedClasses: [.shadowScout],
            modifiers: EquipmentModifiers(backstabFlatDamage: 1),
            specialEffectId: nil,
            description: "+1 kerusakan tetap dari belakang."
        ),
        EquipmentTemplate(
            templateId: "simple_bandage_bag",
            name: "Tas Perban Sederhana",
            rarity: .common,
            slot: .weaponOrTool,
            allowedClasses: [.fieldMedic],
            modifiers: EquipmentModifiers(),
            specialEffectId: "heal_boost_3_once",
            description: "Pemulihan jadi 3 HP sekali per gelombang."
        ),
        EquipmentTemplate(
            templateId: "thin_leather_vest",
            name: "Rompi Kulit Tipis",
            rarity: .common,
            slot: .armorOrCharm,
            allowedClasses: allClasses,
            modifiers: EquipmentModifiers(maxHp: 1),
            specialEffectId: nil,
            description: "+1 Max HP."
        ),
        EquipmentTemplate(
            templateId: "framed_wooden_shield",
            name: "Perisai Kayu Berbingkai",
            rarity: .common,
            slot: .armorOrCharm,
            allowedClasses: [.shieldGuard, .lineLancer],
            modifiers: EquipmentModifiers(defenseFront: 1),
            specialEffectId: nil,
            description: "+1 DEF dari depan."
        ),
        EquipmentTemplate(
            templateId: "wall_spike_boots",
            name: "Sepatu Paku Tembok",
            rarity: .common,
            slot: .armorOrCharm,
            allowedClasses: allClasses,
            modifiers: EquipmentModifiers(wallCostOverride: 1),
            specialEffectId: nil,
            description: "Biaya naik Tembok jadi 1 gerak."
        ),
        EquipmentTemplate(
            templateId: "guard_badge",
            name: "Lencana Pengawal",
            rarity: .common,
            slot: .armorOrCharm,
            allowedClasses: allClasses,
            modifiers: EquipmentModifiers(),
            specialEffectId: "ignore_shaken_once",
            description: "Tolak 1x status goyah per sesi pertempuran."
        )
    ]

    // MARK: - Perlengkapan Langka (6 item)
    static let rares: [EquipmentTemplate] = [
        EquipmentTemplate(
            templateId: "tower_impact_hammer",
            name: "Palu Bentur Menara",
            rarity: .rare,
            slot: .weaponOrTool,
            allowedClasses: [.shieldGuard, .lineLancer],
            modifiers: EquipmentModifiers(attack: 1, collisionDamage: 1),
            specialEffectId: nil,
            description: "+1 ATK, +1 kerusakan benturan."
        ),
        EquipmentTemplate(
            templateId: "gap_piercer_bow",
            name: "Busur Penembus Celah",
            rarity: .rare,
            slot: .weaponOrTool,
            allowedClasses: [.sharpshooter],
            modifiers: EquipmentModifiers(attack: 1, ignoreWallDef: 1),
            specialEffectId: nil,
            description: "+1 ATK, abaikan 1 DEF dari Tembok."
        ),
        EquipmentTemplate(
            templateId: "execution_kukri",
            name: "Kukri Eksekusi",
            rarity: .rare,
            slot: .weaponOrTool,
            allowedClasses: [.shadowScout],
            modifiers: EquipmentModifiers(backstabMultiplierOverride: 1.40),
            specialEffectId: "step_back_on_kill",
            description: "Pengali belakang jadi 1,40; tumbangan memberi mundur 1 petak sisa."
        ),
        EquipmentTemplate(
            templateId: "triage_staff",
            name: "Tongkat Triage",
            rarity: .rare,
            slot: .weaponOrTool,
            allowedClasses: [.fieldMedic],
            modifiers: EquipmentModifiers(),
            specialEffectId: "revive_with_3hp_shield",
            description: "Bangkitkan unit sekarat dengan 3 HP + 1 lapis perisai."
        ),
        EquipmentTemplate(
            templateId: "ember_cloak",
            name: "Mantel Tahan Bara",
            rarity: .rare,
            slot: .armorOrCharm,
            allowedClasses: allClasses,
            modifiers: EquipmentModifiers(pushCollisionTakenDelta: -1),
            specialEffectId: "fire_immune",
            description: "Kebal Zona Api, -1 kerusakan benturan saat terdorong."
        ),
        EquipmentTemplate(
            templateId: "light_iron_armor",
            name: "Zirah Besi Ringan",
            rarity: .rare,
            slot: .armorOrCharm,
            allowedClasses: allClasses,
            modifiers: EquipmentModifiers(defenseMelee: 1, maxHp: 1),
            specialEffectId: nil,
            description: "+1 Max HP, +1 DEF jarak dekat."
        )
    ]

    // MARK: - Perlengkapan Elit (4 item)
    static let elites: [EquipmentTemplate] = [
        EquipmentTemplate(
            templateId: "gate_breaker_mace",
            name: "Gada Penghancur Gerbang",
            rarity: .elite,
            slot: .weaponOrTool,
            allowedClasses: [.shieldGuard, .lineLancer],
            modifiers: EquipmentModifiers(attack: 2),
            specialEffectId: "push_elite_front_and_rally_on_kill",
            description: "+2 ATK, dorong elit non-raksasa dari depan; tumbangan hapus goyah sekutu bersebelahan."
        ),
        EquipmentTemplate(
            templateId: "tower_rail_rifle",
            name: "Senapan Rel Menara",
            rarity: .elite,
            slot: .weaponOrTool,
            allowedClasses: [.sharpshooter],
            modifiers: EquipmentModifiers(attack: 2),
            specialEffectId: "pierce_rubble_hit_behind",
            description: "+2 ATK, hancurkan 1 rintangan rapuh pertama lalu mengenai target di belakangnya."
        ),
        EquipmentTemplate(
            templateId: "whole_shadow_cloak",
            name: "Jubah Bayangan Utuh",
            rarity: .elite,
            slot: .armorOrCharm,
            allowedClasses: allClasses,
            modifiers: EquipmentModifiers(moveRange: 1),
            specialEffectId: "prevent_instant_overkill_once",
            description: "+1 gerak, meniadakan 1x kematian instan akibat serangan tunggal > Max HP."
        ),
        EquipmentTemplate(
            templateId: "ancient_commander_medal",
            name: "Medali Komandan Kuno",
            rarity: .elite,
            slot: .armorOrCharm,
            allowedClasses: allClasses,
            modifiers: EquipmentModifiers(),
            specialEffectId: "aura_rally_on_revive_or_death",
            description: "Sekali per pertempuran saat bangkit/gugur, sekutu radius 2 pulih goyah & +1 ATK."
        )
    ]

    static let allTemplates: [EquipmentTemplate] = starters + rares + elites

    static func template(id: String) -> EquipmentTemplate? {
        allTemplates.first(where: { $0.templateId == id })
    }
}
