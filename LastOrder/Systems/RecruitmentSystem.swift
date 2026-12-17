import Foundation

enum RecruitmentRoleFilter: String, Codable, Sendable {
    case any
    case frontline
    case supportOrRanged = "support_or_ranged"
}

enum RecruitmentError: Error, LocalizedError {
    case insufficientCoins(required: Int, available: Int)
    case barracksFull(capacity: Int)

    var errorDescription: String? {
        switch self {
        case .insufficientCoins(let req, let avail):
            return "Koin tidak cukup (butuh \(req), tersedia \(avail))."
        case .barracksFull(let cap):
            return "Kapasitas barak penuh (\(cap) unit)."
        }
    }
}

struct RecruitmentPullResult: Sendable {
    let unit: Unit
    let costCoins: Int
    let triggeredThreeStarPity: Bool
    let triggeredFourStarPity: Bool
    let updatedPity: PityCounters
}

/// Sistem rekrutmen deterministik:
/// Peluang 55/30/12/3% (Lv.3: 50/35/12/3%), bobot kelas 24/24/20/16/16%,
/// ambang kepastian (pity) ke-6 untuk ≥3★ (80/20%) dan ke-21 untuk 4★.
enum RecruitmentSystem {
    static func pullCost(roleFilter: RecruitmentRoleFilter, recruitmentFacilityLevel: Int) -> Int {
        switch roleFilter {
        case .any:
            return GameConstants.Recruitment.regularCostCoins
        case .frontline, .supportOrRanged:
            return recruitmentFacilityLevel >= 2
                ? GameConstants.Recruitment.roleSelectionCostLv2Coins
                : GameConstants.Recruitment.roleSelectionCostCoins
        }
    }

    /// Menarik 1 unit rekrutan baru sambil memperbarui `pityCounters`, `resources`, dan `rng`.
    static func pullUnit(
        roleFilter: RecruitmentRoleFilter = .any,
        unitId: String,
        spawnPosition: GridCoord = GridCoord(x: 1, y: 2),
        snapshot: inout AutoSaveSnapshot,
        rng: inout DeterministicRNG
    ) throws -> RecruitmentPullResult {
        let activeCount = snapshot.roster.filter { $0.isAlive }.count
        let cap = snapshot.fortressState.facilities.barracksCapacity
        guard activeCount < cap else {
            throw RecruitmentError.barracksFull(capacity: cap)
        }

        let facilityLevel = snapshot.fortressState.facilities.recruitmentAndMemorial
        let cost = pullCost(roleFilter: roleFilter, recruitmentFacilityLevel: facilityLevel)
        guard snapshot.fortressState.resources.coins >= cost else {
            throw RecruitmentError.insufficientCoins(required: cost, available: snapshot.fortressState.resources.coins)
        }

        snapshot.fortressState.resources.coins -= cost

        let result = rollUnit(
            roleFilter: roleFilter,
            unitId: unitId,
            spawnPosition: spawnPosition,
            pity: &snapshot.fortressState.pityCounters,
            recruitmentFacilityLevel: facilityLevel,
            rng: &rng
        )

        snapshot.roster.append(result.unit)
        snapshot.rngState = rng.state
        snapshot.commitSequence += 1

        return RecruitmentPullResult(
            unit: result.unit,
            costCoins: cost,
            triggeredThreeStarPity: result.triggeredThreeStarPity,
            triggeredFourStarPity: result.triggeredFourStarPity,
            updatedPity: snapshot.fortressState.pityCounters
        )
    }

    /// Fungsi murni undian unit (mudah diuji unit secara langsung).
    static func rollUnit(
        roleFilter: RecruitmentRoleFilter,
        unitId: String,
        spawnPosition: GridCoord = GridCoord(x: 1, y: 2),
        pity: inout PityCounters,
        recruitmentFacilityLevel: Int = 1,
        rng: inout DeterministicRNG
    ) -> (unit: Unit, triggeredThreeStarPity: Bool, triggeredFourStarPity: Bool) {
        let nextPullSince4 = pity.sinceFourStar + 1
        let nextPullSince3 = pity.sinceThreeStarOrHigher + 1

        var triggered4 = false
        var triggered3 = false
        let stars: Int

        if nextPullSince4 >= pity.fourStarGuaranteeAt {
            // Ambang kepastian ke-21: pasti Bintang 4
            stars = 4
            triggered4 = true
        } else if nextPullSince3 >= pity.threeStarGuaranteeAt {
            // Ambang kepastian ke-6: 80% Bintang 3, 20% Bintang 4
            let roll = rng.nextInt(in: 1...100)
            stars = roll <= GameConstants.Recruitment.pityThreeStarChancePercent ? 3 : 4
            triggered3 = true
        } else {
            let table = recruitmentFacilityLevel >= 3
                ? GameConstants.Recruitment.level3RarityPercent
                : GameConstants.Recruitment.baseRarityPercent
            let idx = rng.pickWeightedIndex(weights: table.map(\.weight))
            stars = table[idx].stars
        }

        // Reset penghitung sesuai hasil bintang
        if stars >= 4 {
            pity.sinceFourStar = 0
            pity.sinceThreeStarOrHigher = 0
        } else if stars >= 3 {
            pity.sinceThreeStarOrHigher = 0
            pity.sinceFourStar = nextPullSince4
        } else {
            pity.sinceThreeStarOrHigher = nextPullSince3
            pity.sinceFourStar = nextPullSince4
        }

        // Pilih kelas sesuai filter & bobot
        let eligibleClasses: [(classId: UnitClassId, weight: Int)]
        switch roleFilter {
        case .any:
            eligibleClasses = GameConstants.Recruitment.classWeightsPercent
        case .frontline:
            eligibleClasses = GameConstants.Recruitment.classWeightsPercent.filter { $0.classId.isFrontline }
        case .supportOrRanged:
            eligibleClasses = GameConstants.Recruitment.classWeightsPercent.filter { $0.classId.isRangedOrSupport }
        }
        let classIdx = rng.pickWeightedIndex(weights: eligibleClasses.map(\.weight))
        let classId = eligibleClasses[classIdx].classId

        let positive = rng.pickElement(from: UnitCatalog.positiveTraits)
        let flaw = rng.pickElement(from: UnitCatalog.flawTraits)
        let name = rng.pickElement(from: UnitCatalog.recruitNames)

        let template = UnitCatalog.template(for: classId)
        let unit = Unit(
            unitId: unitId,
            name: name,
            classId: classId,
            stars: stars,
            state: .active,
            position: spawnPosition,
            facing: .east,
            stats: template.makeBaseStats(stars: stars),
            growth: UnitGrowth(toughnessMax: GameConstants.Toughness.maxSlots(forStars: stars)),
            traits: UnitTraits(positive: positive, flaw: flaw),
            bonds: [],
            equipment: UnitEquipmentSlots(weaponOrToolId: nil, armorOrCharmId: nil),
            status: UnitStatus(canSplitMove: template.canSplitMove),
            serviceRecord: ServiceRecord()
        )

        return (unit, triggered3, triggered4)
    }

    static func dismissUnit(unitId: String, snapshot: inout AutoSaveSnapshot) -> Int {
        guard let idx = snapshot.roster.firstIndex(where: { $0.unitId == unitId && $0.isAlive }) else {
            return 0
        }
        let refund = GameConstants.Recruitment.dismissRefund(
            forStars: snapshot.roster[idx].stars,
            barracksLevel: snapshot.fortressState.facilities.barracks
        )
        snapshot.roster[idx].state = .dismissed
        snapshot.fortressState.resources.coins += refund
        snapshot.commitSequence += 1
        return refund
    }
}
