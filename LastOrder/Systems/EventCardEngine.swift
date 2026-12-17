import Foundation

/// Mesin pemilih & penerap efek Kartu Kejadian Singkat (maksimal 1 per Fase Evaluasi).
enum EventCardEngine {
    static func pickEligibleCard(for snapshot: AutoSaveSnapshot) -> EventCardInstance? {
        let wave = snapshot.appContext.waveOrFloor
        let hasRecentMemorial = !snapshot.memorialArchive.isEmpty
        let hasBloodDebt = snapshot.roster.contains { $0.isAlive && $0.bonds.contains(where: { $0.type == .bloodDebt }) }
        let hasFatigued = snapshot.roster.contains { $0.isAlive && $0.status.fatigueStacks >= 2 }
        let hasArrogant = snapshot.roster.contains { $0.isAlive && $0.traits.flaw == .arrogant }
        let hasRelicEquipped = snapshot.equipment.contains { $0.relic.isRelic && $0.location.type == .equipped }

        // Prioritas urutan kartu yang paling relevan secara emosional/situasional
        if wave >= 5, let card = EventCardCatalog.card(id: "evt_voice_beyond_wall") {
            return card
        }
        if hasRecentMemorial, let card = EventCardCatalog.card(id: "evt_empty_barracks_seat") {
            return card
        }
        if hasBloodDebt, let card = EventCardCatalog.card(id: "evt_night_after_rescue") {
            return card
        }
        if hasRelicEquipped, let card = EventCardCatalog.card(id: "evt_relic_dispute") {
            return card
        }
        if hasFatigued && wave >= 2, let card = EventCardCatalog.card(id: "evt_frontline_scars") {
            return card
        }
        if hasArrogant, let card = EventCardCatalog.card(id: "evt_low_star_friction") {
            return card
        }
        return nil
    }

    static func applyChoice(_ choice: EventChoice, snapshot: inout AutoSaveSnapshot) {
        for effect in choice.effects {
            switch effect.target {
            case "resources":
                if effect.stat == "coins" {
                    switch effect.operation {
                    case .add: snapshot.fortressState.resources.coins += effect.value
                    case .subtract: snapshot.fortressState.resources.coins = max(0, snapshot.fortressState.resources.coins - effect.value)
                    case .set: snapshot.fortressState.resources.coins = max(0, effect.value)
                    }
                }
            case "all_active_units":
                for i in snapshot.roster.indices where snapshot.roster[i].isAlive {
                    if effect.stat == "shakenTurnsLeft" {
                        snapshot.roster[i].status.shakenTurnsLeft = max(0, effect.value)
                    }
                }
            case "coward_units":
                for i in snapshot.roster.indices where snapshot.roster[i].isAlive && snapshot.roster[i].traits.flaw == .coward {
                    if effect.stat == "shakenTurnsLeft" {
                        snapshot.roster[i].status.shakenTurnsLeft = max(0, effect.value)
                    }
                }
            case "mourning_partner":
                if let idx = snapshot.roster.firstIndex(where: { $0.isAlive && $0.bonds.contains(where: { !$0.partnerAlive }) }) {
                    if effect.stat == "shakenTurnsLeft" {
                        snapshot.roster[idx].status.shakenTurnsLeft = max(0, effect.value)
                    }
                }
            case "fatigued_unit":
                if let idx = snapshot.roster.firstIndex(where: { $0.isAlive && $0.status.fatigueStacks > 0 }) {
                    if effect.stat == "fatigueStacks" && effect.operation == .set {
                        snapshot.roster[idx].status.fatigueStacks = max(0, effect.value)
                    } else if effect.stat == "stateResting" {
                        snapshot.roster[idx].state = .resting
                    }
                }
            case "rescuer", "relic_holder":
                if let idx = snapshot.roster.firstIndex(where: { $0.isAlive }) {
                    if effect.stat == "toughnessProgress" {
                        snapshot.roster[idx].growth.toughnessProgress += Double(effect.value) * 0.5
                    }
                }
            case "featured_pair":
                for i in snapshot.roster.indices where snapshot.roster[i].isAlive && effect.stat == "fatigueStacks" && effect.operation == .subtract {
                    snapshot.roster[i].status.fatigueStacks = max(0, snapshot.roster[i].status.fatigueStacks - effect.value)
                }
            default:
                break
            }
        }
        snapshot.pendingEventCard = nil
        snapshot.commitSequence += 1
    }
}
