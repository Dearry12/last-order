import UIKit

/// Layar Arsip Memorial pola master-detail 7 kolom sesuai GDD Bagian 9 & DATA_SCHEMA.json.
final class MemorialArchiveView: UIView, UITableViewDataSource, UITableViewDelegate {
    var onClose: (() -> Void)?

    private var entries: [MemorialEntry] = []
    private var recruitmentFacilityLevel: Int = 1
    private var selectedIndex: Int = 0

    private let headerBar = UIView()
    private let backButton = UIButton(type: .system)
    private let titleLabel = UILabel()
    private let legacySummaryLabel = UILabel()

    private let tableView = UITableView(frame: .zero, style: .plain)
    private let detailScroll = UIScrollView()
    private let detailStack = UIStackView()
    private let emptyLabel = UILabel()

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

    func configure(entries: [MemorialEntry], recruitmentFacilityLevel: Int) {
        self.entries = entries
        self.recruitmentFacilityLevel = recruitmentFacilityLevel
        self.selectedIndex = 0

        let bonusCoins = recruitmentFacilityLevel >= 2 ? entries.count * 10 : 0
        let totalLegacyText = recruitmentFacilityLevel >= 2
            ? "Pos Rekrutmen Lv.\(recruitmentFacilityLevel) · Warisan: +\(bonusCoins) Koin (\(entries.count) arsip)"
            : "Pos Rekrutmen Lv.1 · Tingkatkan ke Lv.2 untuk warisan 10 koin/arsip"
        legacySummaryLabel.text = totalLegacyText

        emptyLabel.isHidden = !entries.isEmpty
        tableView.isHidden = entries.isEmpty
        detailScroll.isHidden = entries.isEmpty

        tableView.reloadData()
        if !entries.isEmpty {
            tableView.selectRow(at: IndexPath(row: 0, section: 0), animated: false, scrollPosition: .top)
            renderDetail(for: entries[0])
        }
    }

    private func setupUI() {
        let safe = safeAreaLayoutGuide

        headerBar.translatesAutoresizingMaskIntoConstraints = false
        headerBar.backgroundColor = ColorPalette.panelSurface
        headerBar.layer.borderColor = ColorPalette.panelBorderHighContrast.cgColor
        headerBar.layer.borderWidth = 1
        headerBar.layer.cornerRadius = 8
        addSubview(headerBar)

        backButton.translatesAutoresizingMaskIntoConstraints = false
        backButton.setTitle("‹ Kembali", for: .normal)
        backButton.setTitleColor(ColorPalette.commander, for: .normal)
        backButton.titleLabel?.font = .systemFont(ofSize: 13, weight: .bold)
        backButton.layer.borderColor = ColorPalette.commander.withAlphaComponent(0.6).cgColor
        backButton.layer.borderWidth = 1
        backButton.layer.cornerRadius = 6
        backButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        backButton.addTarget(self, action: #selector(didTapClose), for: .touchUpInside)
        headerBar.addSubview(backButton)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "ARSIP MEMORIAL"
        titleLabel.font = .systemFont(ofSize: 14, weight: .bold)
        titleLabel.textColor = ColorPalette.textPrimary
        headerBar.addSubview(titleLabel)

        legacySummaryLabel.translatesAutoresizingMaskIntoConstraints = false
        legacySummaryLabel.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        legacySummaryLabel.textColor = ColorPalette.commander
        legacySummaryLabel.textAlignment = .right
        legacySummaryLabel.adjustsFontSizeToFitWidth = true
        legacySummaryLabel.minimumScaleFactor = 0.75
        headerBar.addSubview(legacySummaryLabel)

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = ColorPalette.panelSurface
        tableView.layer.borderColor = ColorPalette.panelBorderHighContrast.cgColor
        tableView.layer.borderWidth = 1
        tableView.layer.cornerRadius = 8
        tableView.separatorColor = ColorPalette.panelBorder
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "MemorialCell")
        addSubview(tableView)

        detailScroll.translatesAutoresizingMaskIntoConstraints = false
        detailScroll.backgroundColor = ColorPalette.panelSurface
        detailScroll.layer.borderColor = ColorPalette.panelBorderHighContrast.cgColor
        detailScroll.layer.borderWidth = 1
        detailScroll.layer.cornerRadius = 8
        addSubview(detailScroll)

        detailStack.translatesAutoresizingMaskIntoConstraints = false
        detailStack.axis = .vertical
        detailStack.spacing = 8
        detailScroll.addSubview(detailStack)

        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyLabel.text = "Belum ada prajurit yang gugur permanen.\nSetiap nama yang gugur akan dicatat abadi di sini."
        emptyLabel.font = .systemFont(ofSize: 13, weight: .medium)
        emptyLabel.textColor = ColorPalette.textSecondary
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        addSubview(emptyLabel)

        NSLayoutConstraint.activate([
            headerBar.topAnchor.constraint(equalTo: safe.topAnchor, constant: 6),
            headerBar.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 8),
            headerBar.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -8),
            headerBar.heightAnchor.constraint(equalToConstant: 46),

            backButton.leadingAnchor.constraint(equalTo: headerBar.leadingAnchor, constant: 6),
            backButton.centerYAnchor.constraint(equalTo: headerBar.centerYAnchor),
            backButton.heightAnchor.constraint(equalToConstant: 44),
            backButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 88),

            titleLabel.leadingAnchor.constraint(equalTo: backButton.trailingAnchor, constant: 12),
            titleLabel.centerYAnchor.constraint(equalTo: headerBar.centerYAnchor),

            legacySummaryLabel.leadingAnchor.constraint(greaterThanOrEqualTo: titleLabel.trailingAnchor, constant: 12),
            legacySummaryLabel.trailingAnchor.constraint(equalTo: headerBar.trailingAnchor, constant: -12),
            legacySummaryLabel.centerYAnchor.constraint(equalTo: headerBar.centerYAnchor),

            tableView.topAnchor.constraint(equalTo: headerBar.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 8),
            tableView.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -8),
            tableView.widthAnchor.constraint(equalTo: safe.widthAnchor, multiplier: 0.34),

            detailScroll.topAnchor.constraint(equalTo: headerBar.bottomAnchor, constant: 8),
            detailScroll.leadingAnchor.constraint(equalTo: tableView.trailingAnchor, constant: 8),
            detailScroll.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -8),
            detailScroll.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -8),

            detailStack.topAnchor.constraint(equalTo: detailScroll.contentLayoutGuide.topAnchor, constant: 12),
            detailStack.bottomAnchor.constraint(equalTo: detailScroll.contentLayoutGuide.bottomAnchor, constant: -12),
            detailStack.leadingAnchor.constraint(equalTo: detailScroll.contentLayoutGuide.leadingAnchor, constant: 14),
            detailStack.trailingAnchor.constraint(equalTo: detailScroll.contentLayoutGuide.trailingAnchor, constant: -14),
            detailStack.widthAnchor.constraint(equalTo: detailScroll.frameLayoutGuide.widthAnchor, constant: -28),

            emptyLabel.centerXAnchor.constraint(equalTo: safe.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: safe.centerYAnchor, constant: 20),
            emptyLabel.leadingAnchor.constraint(greaterThanOrEqualTo: safe.leadingAnchor, constant: 24),
            emptyLabel.trailingAnchor.constraint(lessThanOrEqualTo: safe.trailingAnchor, constant: -24)
        ])
    }

    private func renderDetail(for entry: MemorialEntry) {
        detailStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let stars = String(repeating: "★", count: entry.initialStars)
        let className = UnitCatalog.template(for: entry.classId).displayName

        // 7 Kolom Arsip Memorial sesuai GDD Bagian 9
        addSection(
            heading: "1. KODE & IDENTITAS",
            body: "#\(entry.archiveCode) · \(entry.name) (\(className), \(stars))",
            accent: ColorPalette.commander
        )
        addSection(
            heading: "2. SIFAT KEPRIBADIAN",
            body: "Positif: \(entry.traits.positive.displayName) — \(entry.traits.positive.effectSummary)\nKelemahan: \(entry.traits.flaw.displayName) — \(entry.traits.flaw.effectSummary)",
            accent: ColorPalette.tactical
        )
        addSection(
            heading: "3. PENCAPAIAN TEMPUR",
            body: "Gelombang bertahan: \(entry.serviceRecord.wavesSurvived) · Lantai menara: \(entry.serviceRecord.floorsCleared) · Elit ditumbangkan: \(entry.serviceRecord.elitesDefeated) · Tingkat ketangguhan: \(entry.serviceRecord.toughnessLevelsGained)",
            accent: ColorPalette.textSecondary
        )
        let bondText: String
        if let bond = entry.lastBond {
            bondText = "\(bond.type.displayName) bersama \(bond.partnerName) (sejak \(bond.formedAt))"
        } else {
            bondText = "Tidak ada ikatan personal tercatat."
        }
        addSection(heading: "4. IKATAN TERAKHIR", body: bondText, accent: ColorPalette.warning)
        addSection(
            heading: "5. KRONOLOGI GUGUR",
            body: "\(entry.deathChronicle.stageLabel) — \(entry.deathChronicle.summaryText)",
            accent: ColorPalette.danger
        )
        let recovered = entry.gearSummary.recoveredItems.map { "\($0.name) (\($0.relicLabel))" }.joined(separator: ", ")
        let lost = entry.gearSummary.lostItems.map(\.name).joined(separator: ", ")
        let gearText = "Terselamatkan: \(recovered.isEmpty ? "-" : recovered)\nHilang: \(lost.isEmpty ? "-" : lost)"
        addSection(heading: "6. STATUS PERLENGKAPAN", body: gearText, accent: ColorPalette.commander)
        addSection(
            heading: "7. WARISAN & EPITAF",
            body: "Warisan: +\(entry.legacy.coins) Koin, +\(entry.legacy.fiber) Serat\n\"\(entry.epitaph)\"",
            accent: ColorPalette.safe
        )
    }

    private func addSection(heading: String, body: String, accent: UIColor) {
        let card = UIView()
        card.backgroundColor = ColorPalette.background.withAlphaComponent(0.75)
        card.layer.cornerRadius = 6
        card.layer.borderColor = accent.withAlphaComponent(0.45).cgColor
        card.layer.borderWidth = 1

        let hLabel = UILabel()
        hLabel.text = heading
        hLabel.font = .systemFont(ofSize: 10.5, weight: .bold)
        hLabel.textColor = accent

        let bLabel = UILabel()
        bLabel.text = body
        bLabel.font = .monospacedDigitSystemFont(ofSize: 11.5, weight: .regular)
        bLabel.textColor = ColorPalette.textPrimary
        bLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [hLabel, bLabel])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 3
        card.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 7),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -7),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 10),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -10)
        ])

        detailStack.addArrangedSubview(card)
    }

    @objc private func didTapClose() {
        onClose?()
    }

    // MARK: - UITableView

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        entries.count
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        50
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "MemorialCell", for: indexPath)
        let entry = entries[indexPath.row]
        var cfg = cell.defaultContentConfiguration()
        cfg.text = "#\(entry.archiveCode)  \(entry.name)"
        cfg.textProperties.color = ColorPalette.textPrimary
        cfg.textProperties.font = .systemFont(ofSize: 13, weight: .bold)
        cfg.secondaryText = "\(UnitCatalog.template(for: entry.classId).displayName) · \(entry.deathChronicle.stageLabel)"
        cfg.secondaryTextProperties.color = ColorPalette.textSecondary
        cfg.secondaryTextProperties.font = .systemFont(ofSize: 11)
        cell.contentConfiguration = cfg
        cell.backgroundColor = ColorPalette.panelSurface

        let sel = UIView()
        sel.backgroundColor = ColorPalette.danger.withAlphaComponent(0.22)
        cell.selectedBackgroundView = sel
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        selectedIndex = indexPath.row
        renderDetail(for: entries[indexPath.row])
    }
}
