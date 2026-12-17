import Foundation

enum EventCardCatalog {
    static let all: [EventCardInstance] = [
        EventCardInstance(
            eventId: "evt_low_star_friction",
            title: "Friksi Bintang Rendah",
            triggerBadge: "Moral Barak",
            conditions: EventCardConditions(
                requireRecentMemorial: false,
                requireBondType: nil,
                minWaveOrFloor: 1,
                cooldownRuns: 1
            ),
            featuredUnitSlots: ["arrogant_unit", "low_star_unit"],
            narrativeText: "Ketegangan pecah di ruang persiapan saat prajurit berpangkat tinggi meragukan kesiapan rekan bintang rendah menahan barisan depan gelombang berikutnya.",
            choices: [
                EventChoice(
                    choiceId: "a_calm_friction",
                    label: "Redam ketegangan dan ratakan tugas",
                    effects: [
                        EventEffect(target: "all_active_units", stat: "shakenTurnsLeft", operation: .set, value: 0, tone: .positive)
                    ]
                ),
                EventChoice(
                    choiceId: "b_challenge_pride",
                    label: "Tantang keduanya membuktikan diri",
                    effects: [
                        EventEffect(target: "featured_pair", stat: "rivalryBoost", operation: .add, value: 1, tone: .positive),
                        EventEffect(target: "featured_pair", stat: "synergyPenaltyTurns", operation: .set, value: 1, tone: .warning)
                    ]
                )
            ]
        ),
        EventCardInstance(
            eventId: "evt_night_after_rescue",
            title: "Malam Setelah Penyelamatan",
            triggerBadge: "Hutang Nyawa",
            conditions: EventCardConditions(
                requireRecentMemorial: false,
                requireBondType: .bloodDebt,
                minWaveOrFloor: 1,
                cooldownRuns: 1
            ),
            featuredUnitSlots: ["rescuer", "rescued"],
            narrativeText: "Luka perban masih basah, namun ikatan baru terbentuk setelah penyelamatan di ambang maut. Keduanya duduk berjaga menunggu perintah untuk malam ini.",
            choices: [
                EventChoice(
                    choiceId: "a_rest_together",
                    label: "Izinkan istirahat untuk memulihkan tenaga",
                    effects: [
                        EventEffect(target: "featured_pair", stat: "fatigueStacks", operation: .subtract, value: 1, tone: .positive)
                    ]
                ),
                EventChoice(
                    choiceId: "b_night_drill",
                    label: "Gunakan momentum untuk latihan malam",
                    effects: [
                        EventEffect(target: "rescuer", stat: "toughnessProgress", operation: .add, value: 1, tone: .positive)
                    ]
                )
            ]
        ),
        EventCardInstance(
            eventId: "evt_empty_barracks_seat",
            title: "Meja Kosong di Barak",
            triggerBadge: "Duka Memorial",
            conditions: EventCardConditions(
                requireRecentMemorial: true,
                requireBondType: nil,
                minWaveOrFloor: 1,
                cooldownRuns: 1
            ),
            featuredUnitSlots: ["mourning_partner", "fallen_memorial_unit"],
            narrativeText: "Bangku di sudut barak masih dibiarkan utuh dengan segelas air dingin yang belum tersentuh. Rekan-rekan yang tersisa menunggu keputusan sebelum matahari terbit.",
            choices: [
                EventChoice(
                    choiceId: "a_moment_of_silence",
                    label: "Bacakan nama dan beri hening sejenak",
                    effects: [
                        EventEffect(target: "all_active_units", stat: "shakenTurnsLeft", operation: .set, value: 0, tone: .positive)
                    ]
                ),
                EventChoice(
                    choiceId: "b_reorganize_rations",
                    label: "Perintahkan pembersihan dan bagi sisa jatah",
                    effects: [
                        EventEffect(target: "resources", stat: "coins", operation: .add, value: 10, tone: .positive),
                        EventEffect(target: "mourning_partner", stat: "shakenTurnsLeft", operation: .set, value: 1, tone: .warning)
                    ]
                )
            ]
        ),
        EventCardInstance(
            eventId: "evt_frontline_scars",
            title: "Sisa Luka di Garis Depan",
            triggerBadge: "Kelelahan",
            conditions: EventCardConditions(
                requireRecentMemorial: false,
                requireBondType: nil,
                minWaveOrFloor: 2,
                cooldownRuns: 1
            ),
            featuredUnitSlots: ["fatigued_unit"],
            narrativeText: "Dua sesi beruntun menahan benturan mulai membebani langkah unit garis depan. Anda harus memilih antara memberi istirahat penuh atau memaksanya tetap turun.",
            choices: [
                EventChoice(
                    choiceId: "a_mandatory_rest",
                    label: "Wajibkan istirahat 1 gelombang, pulih gratis",
                    effects: [
                        EventEffect(target: "fatigued_unit", stat: "fatigueStacks", operation: .set, value: 0, tone: .positive),
                        EventEffect(target: "fatigued_unit", stat: "stateResting", operation: .set, value: 1, tone: .warning)
                    ]
                ),
                EventChoice(
                    choiceId: "b_force_deploy",
                    label: "Paksa turun di barisan utama",
                    effects: [
                        EventEffect(target: "fatigued_unit", stat: "shakenIfBelowHalfHp", operation: .set, value: 1, tone: .warning)
                    ]
                )
            ]
        ),
        EventCardInstance(
            eventId: "evt_relic_dispute",
            title: "Perebutan Peninggalan",
            triggerBadge: "Tekad Pendahulu",
            conditions: EventCardConditions(
                requireRecentMemorial: false,
                requireBondType: nil,
                minWaveOrFloor: 2,
                cooldownRuns: 1
            ),
            featuredUnitSlots: ["relic_holder", "fallen_friend"],
            narrativeText: "Perlengkapan peninggalan bertanda Tekad Pendahulu kini dipegang unit di luar ikatan lama. Sahabat mendiang menatapnya dengan perasaan campur aduk.",
            choices: [
                EventChoice(
                    choiceId: "a_pass_to_friend",
                    label: "Serahkan peninggalan kepada sahabat mendiang",
                    effects: [
                        EventEffect(target: "featured_pair", stat: "bondStrengthen", operation: .add, value: 1, tone: .positive)
                    ]
                ),
                EventChoice(
                    choiceId: "b_keep_relic",
                    label: "Pertahankan pada pemakai saat ini",
                    effects: [
                        EventEffect(target: "relic_holder", stat: "toughnessProgress", operation: .add, value: 1, tone: .positive),
                        EventEffect(target: "fallen_friend", stat: "synergyPenaltyTurns", operation: .set, value: 1, tone: .warning)
                    ]
                )
            ]
        ),
        EventCardInstance(
            eventId: "evt_voice_beyond_wall",
            title: "Suara dari Balik Tembok",
            triggerBadge: "Gelombang Akhir",
            conditions: EventCardConditions(
                requireRecentMemorial: false,
                requireBondType: nil,
                minWaveOrFloor: 5,
                cooldownRuns: 1
            ),
            featuredUnitSlots: ["all_active_units"],
            narrativeText: "Gema langkah berat dari kegelapan menandakan gelombang penentuan tiba. Seluruh pasukan memandang gerbang terakhir menanti satu perintah pembuka.",
            choices: [
                EventChoice(
                    choiceId: "a_tyrant_speech",
                    label: "Pidato tiran: paksa dorongan keras",
                    effects: [
                        EventEffect(target: "all_active_units", stat: "openingCollisionBonus", operation: .add, value: 1, tone: .positive),
                        EventEffect(target: "coward_units", stat: "shakenTurnsLeft", operation: .set, value: 1, tone: .warning)
                    ]
                ),
                EventChoice(
                    choiceId: "b_promise_return",
                    label: "Janji pulang: teguhkan mental regu",
                    effects: [
                        EventEffect(target: "all_active_units", stat: "shakenImmunityTurns", operation: .set, value: 2, tone: .positive)
                    ]
                )
            ]
        )
    ]

    static func card(id: String) -> EventCardInstance? {
        all.first(where: { $0.eventId == id })
    }
}
