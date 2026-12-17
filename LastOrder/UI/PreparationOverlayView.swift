import UIKit

/// Overlay Fase Persiapan Benteng (layar lanskap iPhone):
/// - 5 Fasilitas Benteng Level 1–3 lengkap biaya & efek sesuai docs/GDD.md
/// - Perbaikan gerbang, penempaan dasar, rekrutmen reguler/seleksi peran + pity 6 & 21
/// - Slide-over drawer untuk **Barak & Perlengkapan** (2 slot + badge emas Tekad Pendahulu)
/// - Slide-over drawer untuk **Pratinjau Gelombang** berikutnya
final class PreparationOverlayView: UIView {
    enum DrawerMode {
        case none
        case barracks
        case wavePreview
    }

    var onStartNextWave: (() -> Void)?
    var onOpenMemorial: (() -> Void)?
    var onRepairGate: (() -> Void)?
    var onForgeStarter: (() -> Void)?
    var onRecruit: ((RecruitmentRoleFilter) -> Void)?
    var onUpgradeFacility: ((FacilityType) -> Void)?
    var onHealUnit: ((String) -> Void)?
    var onTrainUnit: ((String) -> Void)?
    var onCycleEquipment: ((String, EquipmentSlot) -> Void)?

    private var currentSnapshot: AutoSaveSnapshot?
    private var drawerMode: DrawerMode = .none

    // Header
    private let headerBar = UIView()
    private let titleLabel = UILabel()
    private let resourceLabel = UILabel()
    private let memorialButton = UIButton(type: .system)
    private let barracksButton = UIButton(type: .system)
    private let previewButton = UIButton(type: .system)
    private let startWaveButton = UIButton(type: .system)

    // Feedback strip
    private let statusBanner = UILabel()

    // Main 2-column area
    private let leftScroll = UIScrollView()
    private let leftStack = UIStackView()
    private let rightScroll = UIScrollView()
    private let rightStack = UIStackView()

    // Slide-over drawer
    private let drawerDim = UIView()
    private let drawerContainer = UIView()
    private let drawerTitle = UILabel()
    private let drawerCloseButton = UIButton(type: .system)
    private let drawerScroll = UIScrollView()
    private let drawerStack = UIStackView()
    private var drawerTrailingConstraint: NSLayoutConstraint!

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = ColorPalette.background
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        backgroundColor = ColorPalette.background
        setupUI()
    }

    func showStatus(_ message: String, isError: Bool = false) {
        statusBanner.text = message
        statusBanner.textColor = isError ? ColorPalette.danger : ColorPalette.safe
        statusBanner.isHidden = false
    }

    func configure(with snapshot: AutoSaveSnapshot) {
        self.currentSnapshot = snapshot
        let nextWave = snapshot.appContext.waveOrFloor
        let res = snapshot.fortressState.resources
        let fs = snapshot.fortressState

        titleLabel.text = "PERSIAPAN · GEL \(nextWave)"
        resourceLabel.text = "GERBANG \(fs.gateHp)/\(fs.gateMaxHp)  •  \(res.coins) Koin  •  \(res.iron) Besi  •  \(res.fiber) Serat  •  \(res.towerCore) Inti"
        startWaveButton.setTitle("Mulai Gel \(nextWave)", for: .normal)

        rebuildLeftColumn(snapshot: snapshot)
        rebuildRightColumn(snapshot: snapshot)
        if drawerMode != .none {
            rebuildDrawerContent(snapshot: snapshot)
        }
    }

    private func setupUI() {
        let safe = safeAreaLayoutGuide

        // Header bar
        headerBar.translatesAutoresizingMaskIntoConstraints = false
        headerBar.backgroundColor = ColorPalette.panelSurface
        headerBar.layer.borderColor = ColorPalette.panelBorderHighContrast.cgColor
        headerBar.layer.borderWidth = 1
        headerBar.layer.cornerRadius = 8
        addSubview(headerBar)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = .systemFont(ofSize: 13, weight: .bold)
        titleLabel.textColor = ColorPalette.commander
        headerBar.addSubview(titleLabel)

        resourceLabel.translatesAutoresizingMaskIntoConstraints = false
        resourceLabel.font = .monospacedDigitSystemFont(ofSize: 10.5, weight: .semibold)
        resourceLabel.textColor = ColorPalette.textPrimary
        resourceLabel.adjustsFontSizeToFitWidth = true
        resourceLabel.minimumScaleFactor = 0.72
        headerBar.addSubview(resourceLabel)

        styleHeaderButton(memorialButton, title: "Memorial", border: ColorPalette.textSecondary, fg: ColorPalette.textPrimary, bg: ColorPalette.background)
        memorialButton.addTarget(self, action: #selector(didTapMemorial), for: .touchUpInside)

        styleHeaderButton(barracksButton, title: "Barak", border: ColorPalette.tactical, fg: ColorPalette.tactical, bg: ColorPalette.tactical.withAlphaComponent(0.14))
        barracksButton.addTarget(self, action: #selector(didTapBarracks), for: .touchUpInside)

        styleHeaderButton(previewButton, title: "Gelombang", border: ColorPalette.warning, fg: ColorPalette.warning, bg: ColorPalette.warning.withAlphaComponent(0.14))
        previewButton.addTarget(self, action: #selector(didTapPreview), for: .touchUpInside)

        styleHeaderButton(startWaveButton, title: "Mulai Gel", border: ColorPalette.commander, fg: ColorPalette.background, bg: ColorPalette.commander)
        startWaveButton.addTarget(self, action: #selector(didTapStartWave), for: .touchUpInside)

        let btnRow = UIStackView(arrangedSubviews: [memorialButton, barracksButton, previewButton, startWaveButton])
        btnRow.translatesAutoresizingMaskIntoConstraints = false
        btnRow.axis = .horizontal
        btnRow.spacing = 6
        headerBar.addSubview(btnRow)

        statusBanner.translatesAutoresizingMaskIntoConstraints = false
        statusBanner.font = .systemFont(ofSize: 11, weight: .semibold)
        statusBanner.textAlignment = .center
        statusBanner.isHidden = true
        addSubview(statusBanner)

        // Left & Right scroll columns
        for (scroll, stack) in [(leftScroll, leftStack), (rightScroll, rightStack)] {
            scroll.translatesAutoresizingMaskIntoConstraints = false
            scroll.backgroundColor = ColorPalette.panelSurface
            scroll.layer.cornerRadius = 8
            scroll.layer.borderColor = ColorPalette.panelBorderHighContrast.cgColor
            scroll.layer.borderWidth = 1
            addSubview(scroll)

            stack.translatesAutoresizingMaskIntoConstraints = false
            stack.axis = .vertical
            stack.spacing = 8
            scroll.addSubview(stack)
        }

        // Slide-over drawer
        drawerDim.translatesAutoresizingMaskIntoConstraints = false
        drawerDim.backgroundColor = ColorPalette.background.withAlphaComponent(0.68)
        drawerDim.isHidden = true
        drawerDim.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(closeDrawer)))
        addSubview(drawerDim)

        drawerContainer.translatesAutoresizingMaskIntoConstraints = false
        drawerContainer.backgroundColor = ColorPalette.panelSurface
        drawerContainer.layer.borderColor = ColorPalette.commander.withAlphaComponent(0.65).cgColor
        drawerContainer.layer.borderWidth = 1.4
        drawerContainer.layer.cornerRadius = 10
        drawerContainer.isHidden = true
        addSubview(drawerContainer)

        drawerTitle.translatesAutoresizingMaskIntoConstraints = false
        drawerTitle.font = .systemFont(ofSize: 13.5, weight: .bold)
        drawerTitle.textColor = ColorPalette.commander
        drawerContainer.addSubview(drawerTitle)

        styleHeaderButton(drawerCloseButton, title: "Tutup", border: ColorPalette.panelBorderHighContrast, fg: ColorPalette.textPrimary, bg: ColorPalette.background)
        drawerCloseButton.addTarget(self, action: #selector(closeDrawer), for: .touchUpInside)
        drawerContainer.addSubview(drawerCloseButton)

        drawerScroll.translatesAutoresizingMaskIntoConstraints = false
        drawerContainer.addSubview(drawerScroll)

        drawerStack.translatesAutoresizingMaskIntoConstraints = false
        drawerStack.axis = .vertical
        drawerStack.spacing = 8
        drawerScroll.addSubview(drawerStack)

        drawerTrailingConstraint = drawerContainer.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -6)

        NSLayoutConstraint.activate([
            headerBar.topAnchor.constraint(equalTo: safe.topAnchor, constant: 4),
            headerBar.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 8),
            headerBar.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -8),
            headerBar.heightAnchor.constraint(equalToConstant: 50),

            titleLabel.leadingAnchor.constraint(equalTo: headerBar.leadingAnchor, constant: 10),
            titleLabel.topAnchor.constraint(equalTo: headerBar.topAnchor, constant: 7),

            resourceLabel.leadingAnchor.constraint(equalTo: headerBar.leadingAnchor, constant: 10),
            resourceLabel.bottomAnchor.constraint(equalTo: headerBar.bottomAnchor, constant: -6),
            resourceLabel.trailingAnchor.constraint(lessThanOrEqualTo: btnRow.leadingAnchor, constant: -8),

            btnRow.trailingAnchor.constraint(equalTo: headerBar.trailingAnchor, constant: -6),
            btnRow.centerYAnchor.constraint(equalTo: headerBar.centerYAnchor),
            btnRow.heightAnchor.constraint(equalToConstant: 44),

            statusBanner.topAnchor.constraint(equalTo: headerBar.bottomAnchor, constant: 3),
            statusBanner.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 12),
            statusBanner.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -12),

            leftScroll.topAnchor.constraint(equalTo: headerBar.bottomAnchor, constant: 20),
            leftScroll.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 8),
            leftScroll.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -6),
            leftScroll.widthAnchor.constraint(equalTo: safe.widthAnchor, multiplier: 0.44),

            rightScroll.topAnchor.constraint(equalTo: headerBar.bottomAnchor, constant: 20),
            rightScroll.leadingAnchor.constraint(equalTo: leftScroll.trailingAnchor, constant: 8),
            rightScroll.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -8),
            rightScroll.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -6),

            leftStack.topAnchor.constraint(equalTo: leftScroll.contentLayoutGuide.topAnchor, constant: 10),
            leftStack.bottomAnchor.constraint(equalTo: leftScroll.contentLayoutGuide.bottomAnchor, constant: -10),
            leftStack.leadingAnchor.constraint(equalTo: leftScroll.contentLayoutGuide.leadingAnchor, constant: 10),
            leftStack.trailingAnchor.constraint(equalTo: leftScroll.contentLayoutGuide.trailingAnchor, constant: -10),
            leftStack.widthAnchor.constraint(equalTo: leftScroll.frameLayoutGuide.widthAnchor, constant: -20),

            rightStack.topAnchor.constraint(equalTo: rightScroll.contentLayoutGuide.topAnchor, constant: 10),
            rightStack.bottomAnchor.constraint(equalTo: rightScroll.contentLayoutGuide.bottomAnchor, constant: -10),
            rightStack.leadingAnchor.constraint(equalTo: rightScroll.contentLayoutGuide.leadingAnchor, constant: 10),
            rightStack.trailingAnchor.constraint(equalTo: rightScroll.contentLayoutGuide.trailingAnchor, constant: -10),
            rightStack.widthAnchor.constraint(equalTo: rightScroll.frameLayoutGuide.widthAnchor, constant: -20),

            drawerDim.topAnchor.constraint(equalTo: topAnchor),
            drawerDim.bottomAnchor.constraint(equalTo: bottomAnchor),
            drawerDim.leadingAnchor.constraint(equalTo: leadingAnchor),
            drawerDim.trailingAnchor.constraint(equalTo: trailingAnchor),

            drawerContainer.topAnchor.constraint(equalTo: safe.topAnchor, constant: 6),
            drawerContainer.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -6),
            drawerContainer.widthAnchor.constraint(equalTo: safe.widthAnchor, multiplier: 0.62),
            drawerTrailingConstraint,

            drawerTitle.topAnchor.constraint(equalTo: drawerContainer.topAnchor, constant: 12),
            drawerTitle.leadingAnchor.constraint(equalTo: drawerContainer.leadingAnchor, constant: 12),

            drawerCloseButton.topAnchor.constraint(equalTo: drawerContainer.topAnchor, constant: 4),
            drawerCloseButton.trailingAnchor.constraint(equalTo: drawerContainer.trailingAnchor, constant: -6),
            drawerCloseButton.heightAnchor.constraint(equalToConstant: 44),
            drawerCloseButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 68),

            drawerScroll.topAnchor.constraint(equalTo: drawerCloseButton.bottomAnchor, constant: 6),
            drawerScroll.leadingAnchor.constraint(equalTo: drawerContainer.leadingAnchor, constant: 8),
            drawerScroll.trailingAnchor.constraint(equalTo: drawerContainer.trailingAnchor, constant: -8),
            drawerScroll.bottomAnchor.constraint(equalTo: drawerContainer.bottomAnchor, constant: -8),

            drawerStack.topAnchor.constraint(equalTo: drawerScroll.contentLayoutGuide.topAnchor, constant: 4),
            drawerStack.bottomAnchor.constraint(equalTo: drawerScroll.contentLayoutGuide.bottomAnchor, constant: -8),
            drawerStack.leadingAnchor.constraint(equalTo: drawerScroll.contentLayoutGuide.leadingAnchor, constant: 4),
            drawerStack.trailingAnchor.constraint(equalTo: drawerScroll.contentLayoutGuide.trailingAnchor, constant: -4),
            drawerStack.widthAnchor.constraint(equalTo: drawerScroll.frameLayoutGuide.widthAnchor, constant: -8)
        ])
    }

    private func styleHeaderButton(_ button: UIButton, title: String, border: UIColor, fg: UIColor, bg: UIColor) {
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(title, for: .normal)
        button.setTitleColor(fg, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 11.5, weight: .bold)
        button.backgroundColor = bg
        button.layer.cornerRadius = 7
        button.layer.borderWidth = 1.2
        button.layer.borderColor = border.cgColor
        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
    }

    // MARK: - Kolom Kiri: Layanan Rutin & Rekrutmen (Pity 6 & 21)

    private func rebuildLeftColumn(snapshot: AutoSaveSnapshot) {
        leftStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let fs = snapshot.fortressState
        let pity = fs.pityCounters
        let recLv = fs.facilities.recruitmentAndMemorial
        let roleCost = RecruitmentSystem.pullCost(roleFilter: .frontline, recruitmentFacilityLevel: recLv)

        leftStack.addArrangedSubview(makeSectionHeader("LAYANAN & REKRUTMEN"))

        // Pity Counter Card
        let pityCard = makeCardBox(borderColor: ColorPalette.tactical.withAlphaComponent(0.6))
        let pityLabel = UILabel()
        pityLabel.font = .monospacedDigitSystemFont(ofSize: 11.5, weight: .bold)
        pityLabel.textColor = ColorPalette.tactical
        pityLabel.numberOfLines = 2
        pityLabel.text = "Ambang Kepastian Rekrutmen\n≥3★: \(pity.sinceThreeStarOrHigher)/\(pity.threeStarGuaranteeAt)   •   4★: \(pity.sinceFourStar)/\(pity.fourStarGuaranteeAt)"
        embed(pityLabel, in: pityCard)
        leftStack.addArrangedSubview(pityCard)

        // Tombol Aksi Rutin (>= 44 pt)
        leftStack.addArrangedSubview(makeActionRow(
            title: "Perbaiki Gerbang (+1 HP)",
            subtitle: "\(GameConstants.Economy.gateRepairCostCoins) koin • Saat ini \(fs.gateHp)/\(fs.gateMaxHp)",
            buttonTitle: "Perbaiki",
            accent: ColorPalette.safe,
            enabled: fs.gateHp < fs.gateMaxHp && fs.resources.coins >= GameConstants.Economy.gateRepairCostCoins,
            action: { [weak self] in self?.onRepairGate?() }
        ))

        leftStack.addArrangedSubview(makeActionRow(
            title: "Tempa Perlengkapan Dasar",
            subtitle: "\(GameConstants.Economy.forgeStarterCostCoins) koin + \(GameConstants.Economy.forgeStarterCostIron) Besi",
            buttonTitle: "Tempa",
            accent: ColorPalette.warning,
            enabled: fs.resources.coins >= GameConstants.Economy.forgeStarterCostCoins && fs.resources.iron >= GameConstants.Economy.forgeStarterCostIron,
            action: { [weak self] in self?.onForgeStarter?() }
        ))

        let aliveCount = snapshot.roster.filter(\.isAlive).count
        let cap = fs.facilities.barracksCapacity
        let canRecruitBase = aliveCount < cap

        leftStack.addArrangedSubview(makeActionRow(
            title: "Rekrutmen Reguler (\(aliveCount)/\(cap))",
            subtitle: "30 koin • 55/30/12/3%",
            buttonTitle: "Rekrut",
            accent: ColorPalette.tactical,
            enabled: canRecruitBase && fs.resources.coins >= 30,
            action: { [weak self] in self?.onRecruit?(.any) }
        ))

        leftStack.addArrangedSubview(makeActionRow(
            title: "Seleksi Garis Depan",
            subtitle: "\(roleCost) koin • Penjaga / Tombak",
            buttonTitle: "Pilih",
            accent: ColorPalette.tactical,
            enabled: canRecruitBase && fs.resources.coins >= roleCost,
            action: { [weak self] in self?.onRecruit?(.frontline) }
        ))

        leftStack.addArrangedSubview(makeActionRow(
            title: "Seleksi Pendukung / Jarak Jauh",
            subtitle: "\(roleCost) koin • Penembak / Pengintai / Perawat",
            buttonTitle: "Pilih",
            accent: ColorPalette.tactical,
            enabled: canRecruitBase && fs.resources.coins >= roleCost,
            action: { [weak self] in self?.onRecruit?(.supportOrRanged) }
        ))
    }

    // MARK: - Kolom Kanan: 5 Fasilitas Benteng Level 1–3

    private func rebuildRightColumn(snapshot: AutoSaveSnapshot) {
        rightStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        rightStack.addArrangedSubview(makeSectionHeader("5 FASILITAS BENTENG (WARISAN PERMANEN)"))

        let fs = snapshot.fortressState
        let completedRuns = fs.completedRunsCount ?? 0

        for facility in FacilityType.allCases {
            let level = FortressEconomySystem.currentLevel(of: facility, in: fs.facilities)
            let nextCost = FortressEconomySystem.upgradeCost(for: facility, targetLevel: level + 1)

            var canUpgrade = false
            var costText = "Level Maksimum (Lv.3)"
            if let cost = nextCost {
                var parts = ["\(cost.coins) Koin", "\(cost.iron) Besi"]
                if cost.fiber > 0 { parts.append("\(cost.fiber) Serat") }
                if cost.towerCore > 0 { parts.append("\(cost.towerCore) Inti") }
                costText = "Lv.\(level + 1): " + parts.joined(separator: " + ")
                if cost.requiredCompletedRuns > 0 && completedRuns < cost.requiredCompletedRuns {
                    costText += " (butuh \(cost.requiredCompletedRuns) sesi selesai)"
                } else {
                    canUpgrade = fs.resources.coins >= cost.coins &&
                        fs.resources.iron >= cost.iron &&
                        fs.resources.fiber >= cost.fiber &&
                        fs.resources.towerCore >= cost.towerCore
                }
            }

            let effectText = facilityEffectDescription(facility: facility, level: level)
            rightStack.addArrangedSubview(makeActionRow(
                title: "\(facility.displayName)  •  Lv.\(level)",
                subtitle: "\(effectText)\n\(costText)",
                buttonTitle: level >= 3 ? "Maks" : "Tingkatkan",
                accent: ColorPalette.commander,
                enabled: canUpgrade,
                action: { [weak self] in self?.onUpgradeFacility?(facility) }
            ))
        }
    }

    private func facilityEffectDescription(facility: FacilityType, level: Int) -> String {
        switch facility {
        case .gateAndWall:
            if level == 1 { return "HP maks 10, 1 perangkap/gelombang" }
            if level == 2 { return "HP maks 12, 2 perangkap/gelombang" }
            return "HP maks 14, serangan pertama ke gerbang -1"
        case .barracks:
            if level == 1 { return "Kapasitas 6 unit" }
            if level == 2 { return "7 unit, refund bubar +5 koin" }
            return "8 unit, cadangan pulih 1 kelelahan/gel"
        case .trainingGround:
            if level == 1 { return "Pelatihan 25 koin" }
            if level == 2 { return "Pelatihan 20 koin, simulasi 40 koin + 1 Inti" }
            return "Unit Bintang 1–2 terlatih +1 HP sementara"
        case .fieldHospital:
            if level == 1 { return "Pemulihan 25 koin" }
            if level == 2 { return "Pemulihan 20 koin / 1 Serat" }
            return "Bangkit sekarat bebas kelelahan otomatis"
        case .recruitmentAndMemorial:
            if level == 1 { return "Reguler 30 / Peran 55 koin" }
            if level == 2 { return "Peran 45 koin, warisan 10 koin/arsip" }
            return "Peluang 2★ naik 35%, bonus +1 pity awal"
        }
    }

    // MARK: - Slide-Over Drawer: Barak & Pratinjau Gelombang

    private func openDrawer(_ mode: DrawerMode) {
        drawerMode = mode
        drawerDim.isHidden = false
        drawerContainer.isHidden = false
        if let snap = currentSnapshot {
            rebuildDrawerContent(snapshot: snap)
        }
    }

    @objc private func closeDrawer() {
        drawerMode = .none
        drawerDim.isHidden = true
        drawerContainer.isHidden = true
    }

    private func rebuildDrawerContent(snapshot: AutoSaveSnapshot) {
        drawerStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        switch drawerMode {
        case .none:
            return

        case .barracks:
            drawerTitle.text = "BARAK & PERLENGKAPAN"
            let alive = snapshot.roster.filter(\.isAlive)
            let hospitalLv = snapshot.fortressState.facilities.fieldHospital
            let healCost = hospitalLv >= 2 ? 20 : 25
            let trainLv = snapshot.fortressState.facilities.trainingGround
            let trainCost = trainLv >= 2 ? 20 : 25

            for unit in alive {
                let card = makeCardBox(borderColor: ColorPalette.tactical.withAlphaComponent(0.55))
                let stars = String(repeating: "★", count: unit.stars)
                let tmpl = UnitCatalog.template(for: unit.classId)

                let nameLbl = UILabel()
                nameLbl.font = .systemFont(ofSize: 12.5, weight: .bold)
                nameLbl.textColor = ColorPalette.textPrimary
                nameLbl.text = "\(unit.name) \(stars) · \(tmpl.displayName)"

                let statsLbl = UILabel()
                statsLbl.font = .monospacedDigitSystemFont(ofSize: 10.5, weight: .medium)
                statsLbl.textColor = ColorPalette.textSecondary
                statsLbl.text = "HP \(unit.stats.hp)/\(unit.stats.maxHp) • ATK \(unit.stats.attack) • DEF \(unit.stats.defense) • Ketangguhan \(unit.growth.toughnessSpent)/\(unit.growth.toughnessMax) (Lelah: \(unit.status.fatigueStacks))"

                // 2 Slot perlengkapan dengan penanda emas Tekad Pendahulu
                let wItem = snapshot.equipment.first(where: { $0.itemId == unit.equipment.weaponOrToolId })
                let aItem = snapshot.equipment.first(where: { $0.itemId == unit.equipment.armorOrCharmId })

                let weaponBtn = makeSlotButton(slotLabel: "Senjata", item: wItem) { [weak self] in
                    self?.onCycleEquipment?(unit.unitId, .weaponOrTool)
                }
                let armorBtn = makeSlotButton(slotLabel: "Pelindung", item: aItem) { [weak self] in
                    self?.onCycleEquipment?(unit.unitId, .armorOrCharm)
                }

                let slotRow = UIStackView(arrangedSubviews: [weaponBtn, armorBtn])
                slotRow.axis = .horizontal
                slotRow.spacing = 6
                slotRow.distribution = .fillEqually

                let healBtn = makeSmallButton(title: "Pulih (\(healCost)c)", border: ColorPalette.safe, fg: ColorPalette.safe) { [weak self] in
                    self?.onHealUnit?(unit.unitId)
                }
                let trainBtn = makeSmallButton(title: "Latih (\(trainCost)c)", border: ColorPalette.commander, fg: ColorPalette.commander) { [weak self] in
                    self?.onTrainUnit?(unit.unitId)
                }
                let actRow = UIStackView(arrangedSubviews: [healBtn, trainBtn])
                actRow.axis = .horizontal
                actRow.spacing = 6
                actRow.distribution = .fillEqually

                let stack = UIStackView(arrangedSubviews: [nameLbl, statsLbl, slotRow, actRow])
                stack.axis = .vertical
                stack.spacing = 6
                embed(stack, in: card)
                drawerStack.addArrangedSubview(card)
            }

        case .wavePreview:
            let waveNum = snapshot.appContext.waveOrFloor
            drawerTitle.text = "PRATINJAU GELOMBANG \(waveNum)"
            let def = WaveCatalog.wave(waveNum)

            let rewardCard = makeCardBox(borderColor: ColorPalette.commander.withAlphaComponent(0.6))
            let rLbl = UILabel()
            rLbl.font = .monospacedDigitSystemFont(ofSize: 11.5, weight: .semibold)
            rLbl.textColor = ColorPalette.commander
            rLbl.numberOfLines = 2
            rLbl.text = "Hadiah Dasar: \(def.baseCoins) Koin · Bonus Gerbang Utuh: +\(def.intactGateBonus) · Bonus Taktis: +\(def.tacticalBonus)"
            embed(rLbl, in: rewardCard)
            drawerStack.addArrangedSubview(rewardCard)

            for entry in def.spawns {
                let tmpl = EnemyCatalog.template(for: entry.archetypeId)
                let card = makeCardBox(borderColor: (tmpl.tier == .elite ? ColorPalette.commander : ColorPalette.danger).withAlphaComponent(0.6))
                let title = UILabel()
                title.font = .systemFont(ofSize: 12, weight: .bold)
                title.textColor = tmpl.tier == .elite ? ColorPalette.commander : ColorPalette.danger
                title.text = "\(tmpl.name)  [\(tmpl.tier == .elite ? "ELIT" : "DASAR")]"

                let desc = UILabel()
                desc.font = .monospacedDigitSystemFont(ofSize: 10.5, weight: .regular)
                desc.textColor = ColorPalette.textSecondary
                desc.numberOfLines = 2
                desc.text = "HP \(tmpl.hp) • ATK \(tmpl.attack) • DEF \(tmpl.defense) • Muncul (\(entry.spawnCoord.x + 1),\(entry.spawnCoord.y + 1))\n\(tmpl.description)"

                let st = UIStackView(arrangedSubviews: [title, desc])
                st.axis = .vertical
                st.spacing = 2
                embed(st, in: card)
                drawerStack.addArrangedSubview(card)
            }
        }
    }

    // MARK: - Helpers UI

    private func makeSectionHeader(_ text: String) -> UILabel {
        let lbl = UILabel()
        lbl.text = text
        lbl.font = .systemFont(ofSize: 11, weight: .bold)
        lbl.textColor = ColorPalette.textSecondary
        return lbl
    }

    private func makeCardBox(borderColor: UIColor) -> UIView {
        let box = UIView()
        box.backgroundColor = ColorPalette.background.withAlphaComponent(0.75)
        box.layer.cornerRadius = 7
        box.layer.borderWidth = 1
        box.layer.borderColor = borderColor.cgColor
        return box
    }

    private func embed(_ subview: UIView, in container: UIView) {
        subview.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(subview)
        NSLayoutConstraint.activate([
            subview.topAnchor.constraint(equalTo: container.topAnchor, constant: 8),
            subview.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),
            subview.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 10),
            subview.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10)
        ])
    }

    private func makeActionRow(
        title: String,
        subtitle: String,
        buttonTitle: String,
        accent: UIColor,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> UIView {
        let card = makeCardBox(borderColor: enabled ? accent.withAlphaComponent(0.55) : ColorPalette.panelBorder)

        let tLbl = UILabel()
        tLbl.text = title
        tLbl.font = .systemFont(ofSize: 11.5, weight: .bold)
        tLbl.textColor = ColorPalette.textPrimary

        let sLbl = UILabel()
        sLbl.text = subtitle
        sLbl.font = .monospacedDigitSystemFont(ofSize: 10, weight: .regular)
        sLbl.textColor = ColorPalette.textSecondary
        sLbl.numberOfLines = 2

        let textStack = UIStackView(arrangedSubviews: [tLbl, sLbl])
        textStack.axis = .vertical
        textStack.spacing = 2

        let btn = ActionButton(type: .system)
        btn.setTitle(buttonTitle, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 11, weight: .bold)
        btn.isEnabled = enabled
        btn.backgroundColor = enabled ? accent.withAlphaComponent(0.18) : ColorPalette.panelBorder.withAlphaComponent(0.35)
        btn.setTitleColor(enabled ? accent : ColorPalette.neutral, for: .normal)
        btn.layer.cornerRadius = 7
        btn.layer.borderWidth = 1.2
        btn.layer.borderColor = (enabled ? accent : ColorPalette.panelBorder).cgColor
        btn.onTap = action
        btn.heightAnchor.constraint(equalToConstant: 44).isActive = true
        btn.widthAnchor.constraint(greaterThanOrEqualToConstant: 78).isActive = true

        let row = UIStackView(arrangedSubviews: [textStack, btn])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 8
        embed(row, in: card)
        return card
    }

    private func makeSlotButton(slotLabel: String, item: EquipmentItem?, action: @escaping () -> Void) -> UIButton {
        let btn = ActionButton(type: .system)
        let isRelic = item?.relic.isRelic == true
        let title: String
        if let item {
            title = isRelic ? "★ \(item.name)" : item.name
        } else {
            title = "\(slotLabel): Kosong"
        }
        btn.setTitle(title, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 10.5, weight: .semibold)
        btn.titleLabel?.lineBreakMode = .byTruncatingTail
        btn.setTitleColor(isRelic ? ColorPalette.commander : ColorPalette.textPrimary, for: .normal)
        btn.backgroundColor = isRelic ? ColorPalette.commander.withAlphaComponent(0.14) : ColorPalette.panelSurface
        btn.layer.cornerRadius = 6
        btn.layer.borderWidth = isRelic ? 1.5 : 1.0
        btn.layer.borderColor = (isRelic ? ColorPalette.commander : ColorPalette.panelBorderHighContrast).cgColor
        btn.heightAnchor.constraint(equalToConstant: 44).isActive = true
        btn.onTap = action
        return btn
    }

    private func makeSmallButton(title: String, border: UIColor, fg: UIColor, action: @escaping () -> Void) -> UIButton {
        let btn = ActionButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 11, weight: .bold)
        btn.setTitleColor(fg, for: .normal)
        btn.backgroundColor = border.withAlphaComponent(0.14)
        btn.layer.cornerRadius = 6
        btn.layer.borderWidth = 1.2
        btn.layer.borderColor = border.cgColor
        btn.heightAnchor.constraint(equalToConstant: 44).isActive = true
        btn.onTap = action
        return btn
    }

    @objc private func didTapMemorial() { onOpenMemorial?() }
    @objc private func didTapBarracks() { openDrawer(.barracks) }
    @objc private func didTapPreview() { openDrawer(.wavePreview) }
    @objc private func didTapStartWave() { onStartNextWave?() }
}

private final class ActionButton: UIButton {
    var onTap: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        addTarget(self, action: #selector(handleTap), for: .touchUpInside)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        addTarget(self, action: #selector(handleTap), for: .touchUpInside)
    }

    @objc private func handleTap() {
        onTap?()
    }
}
