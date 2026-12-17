import UIKit
import SpriteKit

final class GameViewController: UIViewController, GameSceneHUDDelegate {
    private var skView: SKView!
    private var gameScene: GameScene!

    // Pita atas ramping (hanya baca + tombol Persiapan cepat)
    private let topBar = UIView()
    private let waveLabel = UILabel()
    private let phaseLabel = UILabel()
    private let resourcesLabel = UILabel()
    private let preparationButton = UIButton(type: .system)

    // Panduan lembut 1 baris pada Gelombang 1 Putaran 1
    private let onboardingPill = UIView()
    private let onboardingLabel = UILabel()

    // Banner Lanjutkan Sesi saat ditemukan autosave yang valid
    private let resumeBanner = UIView()
    private let resumeLabel = UILabel()
    private let resumeButton = UIButton(type: .system)
    private let newRunButton = UIButton(type: .system)
    private var pendingLoadedSave: AutoSaveLoadResult?

    // Kartu info aktor ramping mengambang di tepi yang tidak menutupi target
    private let infoCard = UIView()
    private let infoTitleLabel = UILabel()
    private let infoSubtitleLabel = UILabel()
    private let infoStatsLabel = UILabel()
    private let infoAbilityLabel = UILabel()
    private var infoLeadingConstraint: NSLayoutConstraint!
    private var infoTrailingConstraint: NSLayoutConstraint!

    // Bilah aksi bawah ramping (zona ibu jari)
    private let bottomBar = UIView()
    private let undoButton = UIButton(type: .system)
    private let markOrderButton = UIButton(type: .system)
    private let previewLabel = UILabel()
    private let confirmButton = UIButton(type: .system)
    private let endTurnButton = UIButton(type: .system)

    // Overlay Tahap 4 (layar penuh lanskap dalam safe area)
    private let preparationOverlay = PreparationOverlayView()
    private let memorialOverlay = MemorialArchiveView()
    private let eventCardOverlay = EventCardOverlayView()

    private let topBarHeight: CGFloat = 34
    private let bottomBarHeight: CGFloat = 48

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ColorPalette.background

        setupSKView()
        setupHUD()
        setupStage4Overlays()
        presentSceneIfNeeded()
        checkForExistingSave()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let safe = view.safeAreaLayoutGuide.layoutFrame
        let boardTop = safe.minY + topBarHeight + 6
        let boardBottom = safe.maxY - bottomBarHeight - 6
        let availableHeight = max(120, boardBottom - boardTop)
        let availableWidth = safe.width * 0.90
        let boardX = safe.midX - availableWidth / 2
        let skY = view.bounds.height - boardBottom

        if gameScene != nil {
            gameScene.size = view.bounds.size
            gameScene.updateBoardArea(CGRect(x: boardX, y: skY, width: availableWidth, height: availableHeight))
        }
    }

    func saveCurrentSessionOnBackground() {
        gameScene?.saveOnBackground()
    }

    private func setupSKView() {
        skView = SKView(frame: view.bounds)
        skView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        skView.ignoresSiblingOrder = true
        skView.preferredFramesPerSecond = 60
        skView.showsFPS = false
        skView.showsNodeCount = false
        view.addSubview(skView)
    }

    private func presentSceneIfNeeded() {
        let scene = GameScene(size: view.bounds.size)
        scene.hudDelegate = self
        scene.onWaveCompleted = { [weak self] reward, card in
            guard let self else { return }
            self.preparationOverlay.configure(with: self.gameScene.snapshot)
            self.preparationOverlay.showStatus("Gelombang selesai! +\(reward.totalCoins) Koin")
            self.preparationOverlay.isHidden = false
            if let card {
                self.eventCardOverlay.configure(with: card)
                self.eventCardOverlay.isHidden = false
            }
        }
        scene.onOpenPreparationRequested = { [weak self] in
            self?.showPreparationOverlay()
        }
        gameScene = scene
        skView.presentScene(scene)
    }

    private func checkForExistingSave() {
        guard let loaded = gameScene.loadExistingSaveIfAny() else { return }
        pendingLoadedSave = loaded
        let wave = loaded.snapshot.appContext.waveOrFloor
        let turn = loaded.snapshot.appContext.turnNumber
        let suffix = loaded.source == .backup ? " (cadangan)" : ""
        resumeLabel.text = "Sesi tersimpan: Gelombang \(wave) · Putaran \(turn)\(suffix)"
        resumeBanner.isHidden = false
    }

    private func setupHUD() {
        let safe = view.safeAreaLayoutGuide

        // MARK: Top Bar
        topBar.translatesAutoresizingMaskIntoConstraints = false
        topBar.backgroundColor = ColorPalette.panelSurface.withAlphaComponent(0.95)
        topBar.layer.borderColor = ColorPalette.panelBorderHighContrast.cgColor
        topBar.layer.borderWidth = 1
        topBar.layer.cornerRadius = 8
        view.addSubview(topBar)

        for label in [waveLabel, phaseLabel, resourcesLabel] {
            label.translatesAutoresizingMaskIntoConstraints = false
            label.font = UIFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .semibold)
            label.textColor = ColorPalette.textPrimary
            topBar.addSubview(label)
        }
        phaseLabel.textColor = ColorPalette.commander
        resourcesLabel.textAlignment = .right

        preparationButton.translatesAutoresizingMaskIntoConstraints = false
        preparationButton.setTitle("Persiapan", for: .normal)
        preparationButton.titleLabel?.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        preparationButton.setTitleColor(ColorPalette.commander, for: .normal)
        preparationButton.backgroundColor = ColorPalette.commander.withAlphaComponent(0.14)
        preparationButton.layer.borderColor = ColorPalette.commander.withAlphaComponent(0.8).cgColor
        preparationButton.layer.borderWidth = 1
        preparationButton.layer.cornerRadius = 6
        preparationButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: 8, bottom: 0, right: 8)
        preparationButton.addTarget(self, action: #selector(didTapOpenPreparation), for: .touchUpInside)
        topBar.addSubview(preparationButton)

        // MARK: Resume Session Banner (muncul hanya jika ada auto-save valid)
        resumeBanner.translatesAutoresizingMaskIntoConstraints = false
        resumeBanner.backgroundColor = ColorPalette.panelSurface.withAlphaComponent(0.97)
        resumeBanner.layer.borderColor = ColorPalette.commander.cgColor
        resumeBanner.layer.borderWidth = 1.4
        resumeBanner.layer.cornerRadius = 10
        resumeBanner.isHidden = true
        view.addSubview(resumeBanner)

        resumeLabel.translatesAutoresizingMaskIntoConstraints = false
        resumeLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
        resumeLabel.textColor = ColorPalette.textPrimary
        resumeBanner.addSubview(resumeLabel)

        configureButton(resumeButton, title: "Lanjutkan Sesi")
        resumeButton.backgroundColor = ColorPalette.commander
        resumeButton.setTitleColor(ColorPalette.background, for: .normal)
        resumeButton.layer.borderColor = ColorPalette.commander.cgColor
        resumeButton.addTarget(self, action: #selector(didTapResumeSession), for: .touchUpInside)
        resumeBanner.addSubview(resumeButton)

        configureButton(newRunButton, title: "Mulai Baru")
        newRunButton.backgroundColor = ColorPalette.background
        newRunButton.setTitleColor(ColorPalette.textSecondary, for: .normal)
        newRunButton.layer.borderColor = ColorPalette.panelBorderHighContrast.cgColor
        newRunButton.addTarget(self, action: #selector(didTapDismissResume), for: .touchUpInside)
        resumeBanner.addSubview(newRunButton)

        // MARK: Onboarding Pill (1 baris lembut, tanpa pop-up modal)
        onboardingPill.translatesAutoresizingMaskIntoConstraints = false
        onboardingPill.backgroundColor = ColorPalette.panelSurface.withAlphaComponent(0.92)
        onboardingPill.layer.borderColor = ColorPalette.commander.withAlphaComponent(0.75).cgColor
        onboardingPill.layer.borderWidth = 1
        onboardingPill.layer.cornerRadius = 10
        onboardingPill.isUserInteractionEnabled = false
        view.addSubview(onboardingPill)

        onboardingLabel.translatesAutoresizingMaskIntoConstraints = false
        onboardingLabel.font = UIFont.systemFont(ofSize: 11, weight: .medium)
        onboardingLabel.textColor = ColorPalette.textPrimary
        onboardingLabel.textAlignment = .center
        onboardingLabel.numberOfLines = 1
        onboardingLabel.adjustsFontSizeToFitWidth = true
        onboardingLabel.minimumScaleFactor = 0.78
        onboardingPill.addSubview(onboardingLabel)

        // MARK: Floating Info Card (mengambang di tepi yang tidak menutupi target)
        infoCard.translatesAutoresizingMaskIntoConstraints = false
        infoCard.backgroundColor = ColorPalette.panelSurface.withAlphaComponent(0.95)
        infoCard.layer.borderColor = ColorPalette.panelBorderHighContrast.cgColor
        infoCard.layer.borderWidth = 1.2
        infoCard.layer.cornerRadius = 8
        infoCard.isHidden = true
        infoCard.isUserInteractionEnabled = false
        view.addSubview(infoCard)

        let stack = UIStackView(arrangedSubviews: [infoTitleLabel, infoSubtitleLabel, infoStatsLabel, infoAbilityLabel])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 2
        infoCard.addSubview(stack)

        infoTitleLabel.font = UIFont.systemFont(ofSize: 12.5, weight: .bold)
        infoTitleLabel.textColor = ColorPalette.textPrimary

        infoSubtitleLabel.font = UIFont.systemFont(ofSize: 10.5, weight: .semibold)
        infoSubtitleLabel.textColor = ColorPalette.tactical

        infoStatsLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .medium)
        infoStatsLabel.textColor = ColorPalette.textPrimary

        infoAbilityLabel.font = UIFont.systemFont(ofSize: 10, weight: .regular)
        infoAbilityLabel.textColor = ColorPalette.textSecondary
        infoAbilityLabel.numberOfLines = 2

        // MARK: Bottom Bar
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        bottomBar.backgroundColor = ColorPalette.panelSurface.withAlphaComponent(0.95)
        bottomBar.layer.borderColor = ColorPalette.panelBorderHighContrast.cgColor
        bottomBar.layer.borderWidth = 1
        bottomBar.layer.cornerRadius = 8
        view.addSubview(bottomBar)

        configureButton(undoButton, title: "Batalkan Gerak")
        undoButton.addTarget(self, action: #selector(didTapUndo), for: .touchUpInside)

        configureButton(markOrderButton, title: "Tandai (1)")
        markOrderButton.addTarget(self, action: #selector(didTapMarkOrder), for: .touchUpInside)

        previewLabel.translatesAutoresizingMaskIntoConstraints = false
        previewLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        previewLabel.textColor = ColorPalette.textSecondary
        previewLabel.textAlignment = .center
        previewLabel.numberOfLines = 1
        previewLabel.adjustsFontSizeToFitWidth = true
        previewLabel.minimumScaleFactor = 0.72

        configureButton(confirmButton, title: "Konfirmasi")
        confirmButton.addTarget(self, action: #selector(didTapConfirm), for: .touchUpInside)

        configureButton(endTurnButton, title: "Akhiri Putaran")
        endTurnButton.backgroundColor = ColorPalette.danger.withAlphaComponent(0.20)
        endTurnButton.setTitleColor(ColorPalette.danger, for: .normal)
        endTurnButton.layer.borderColor = ColorPalette.danger.cgColor
        endTurnButton.addTarget(self, action: #selector(didTapEndTurn), for: .touchUpInside)

        [undoButton, markOrderButton, previewLabel, confirmButton, endTurnButton].forEach { bottomBar.addSubview($0) }

        infoLeadingConstraint = infoCard.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 10)
        infoTrailingConstraint = infoCard.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -10)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: safe.topAnchor, constant: 2),
            topBar.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 8),
            topBar.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -8),
            topBar.heightAnchor.constraint(equalToConstant: topBarHeight),

            waveLabel.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 12),
            waveLabel.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),

            phaseLabel.centerXAnchor.constraint(equalTo: topBar.centerXAnchor),
            phaseLabel.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),

            preparationButton.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -6),
            preparationButton.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            preparationButton.heightAnchor.constraint(equalToConstant: 26),

            resourcesLabel.trailingAnchor.constraint(equalTo: preparationButton.leadingAnchor, constant: -10),
            resourcesLabel.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),

            resumeBanner.centerXAnchor.constraint(equalTo: safe.centerXAnchor),
            resumeBanner.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 12),
            resumeBanner.heightAnchor.constraint(greaterThanOrEqualToConstant: 56),

            resumeLabel.leadingAnchor.constraint(equalTo: resumeBanner.leadingAnchor, constant: 14),
            resumeLabel.centerYAnchor.constraint(equalTo: resumeBanner.centerYAnchor),

            newRunButton.trailingAnchor.constraint(equalTo: resumeBanner.trailingAnchor, constant: -8),
            newRunButton.centerYAnchor.constraint(equalTo: resumeBanner.centerYAnchor),
            newRunButton.heightAnchor.constraint(equalToConstant: 44),

            resumeButton.leadingAnchor.constraint(equalTo: resumeLabel.trailingAnchor, constant: 14),
            resumeButton.trailingAnchor.constraint(equalTo: newRunButton.leadingAnchor, constant: -8),
            resumeButton.centerYAnchor.constraint(equalTo: resumeBanner.centerYAnchor),
            resumeButton.heightAnchor.constraint(equalToConstant: 44),

            onboardingPill.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 4),
            onboardingPill.centerXAnchor.constraint(equalTo: safe.centerXAnchor),
            onboardingPill.widthAnchor.constraint(lessThanOrEqualTo: safe.widthAnchor, multiplier: 0.72),

            onboardingLabel.topAnchor.constraint(equalTo: onboardingPill.topAnchor, constant: 3),
            onboardingLabel.bottomAnchor.constraint(equalTo: onboardingPill.bottomAnchor, constant: -3),
            onboardingLabel.leadingAnchor.constraint(equalTo: onboardingPill.leadingAnchor, constant: 10),
            onboardingLabel.trailingAnchor.constraint(equalTo: onboardingPill.trailingAnchor, constant: -10),

            infoCard.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 10),
            infoCard.widthAnchor.constraint(equalToConstant: 196),
            infoLeadingConstraint,

            stack.topAnchor.constraint(equalTo: infoCard.topAnchor, constant: 7),
            stack.bottomAnchor.constraint(equalTo: infoCard.bottomAnchor, constant: -7),
            stack.leadingAnchor.constraint(equalTo: infoCard.leadingAnchor, constant: 9),
            stack.trailingAnchor.constraint(equalTo: infoCard.trailingAnchor, constant: -9),

            bottomBar.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -2),
            bottomBar.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 8),
            bottomBar.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -8),
            bottomBar.heightAnchor.constraint(equalToConstant: bottomBarHeight),

            undoButton.leadingAnchor.constraint(equalTo: bottomBar.leadingAnchor, constant: 6),
            undoButton.centerYAnchor.constraint(equalTo: bottomBar.centerYAnchor),
            undoButton.heightAnchor.constraint(equalToConstant: 44),
            undoButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 108),

            markOrderButton.leadingAnchor.constraint(equalTo: undoButton.trailingAnchor, constant: 8),
            markOrderButton.centerYAnchor.constraint(equalTo: bottomBar.centerYAnchor),
            markOrderButton.heightAnchor.constraint(equalToConstant: 44),
            markOrderButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 86),

            endTurnButton.trailingAnchor.constraint(equalTo: bottomBar.trailingAnchor, constant: -6),
            endTurnButton.centerYAnchor.constraint(equalTo: bottomBar.centerYAnchor),
            endTurnButton.heightAnchor.constraint(equalToConstant: 44),
            endTurnButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 108),

            confirmButton.trailingAnchor.constraint(equalTo: endTurnButton.leadingAnchor, constant: -12),
            confirmButton.centerYAnchor.constraint(equalTo: bottomBar.centerYAnchor),
            confirmButton.heightAnchor.constraint(equalToConstant: 44),
            confirmButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 96),

            previewLabel.leadingAnchor.constraint(equalTo: markOrderButton.trailingAnchor, constant: 8),
            previewLabel.trailingAnchor.constraint(equalTo: confirmButton.leadingAnchor, constant: -8),
            previewLabel.centerYAnchor.constraint(equalTo: bottomBar.centerYAnchor)
        ])
    }

    private func setupStage4Overlays() {
        for overlay in [preparationOverlay, memorialOverlay, eventCardOverlay] {
            overlay.translatesAutoresizingMaskIntoConstraints = false
            overlay.isHidden = true
            view.addSubview(overlay)
            NSLayoutConstraint.activate([
                overlay.topAnchor.constraint(equalTo: view.topAnchor),
                overlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
                overlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                overlay.trailingAnchor.constraint(equalTo: view.trailingAnchor)
            ])
        }

        // Preparation Overlay Callbacks
        preparationOverlay.onStartNextWave = { [weak self] in
            guard let self else { return }
            let nextWave = self.gameScene.snapshot.appContext.waveOrFloor
            self.gameScene.startWave(nextWave)
            self.preparationOverlay.isHidden = true
        }

        preparationOverlay.onOpenMemorial = { [weak self] in
            guard let self else { return }
            let recLv = self.gameScene.snapshot.fortressState.facilities.recruitmentAndMemorial
            self.memorialOverlay.configure(
                entries: self.gameScene.snapshot.memorialArchive,
                recruitmentFacilityLevel: recLv
            )
            self.memorialOverlay.isHidden = false
        }

        preparationOverlay.onRepairGate = { [weak self] in
            guard let self else { return }
            do {
                try self.gameScene.performPreparationMutation { snap, _ in
                    try FortressEconomySystem.repairGate(points: 1, snapshot: &snap)
                }
                self.preparationOverlay.configure(with: self.gameScene.snapshot)
                self.preparationOverlay.showStatus("Gerbang diperbaiki (+1 HP)")
            } catch {
                self.preparationOverlay.showStatus(error.localizedDescription, isError: true)
            }
        }

        preparationOverlay.onForgeStarter = { [weak self] in
            guard let self else { return }
            do {
                let item = try self.gameScene.forgeStarterEquipment()
                self.preparationOverlay.configure(with: self.gameScene.snapshot)
                self.preparationOverlay.showStatus("Berhasil menempa: \(item.name)")
            } catch {
                self.preparationOverlay.showStatus(error.localizedDescription, isError: true)
            }
        }

        preparationOverlay.onRecruit = { [weak self] filter in
            guard let self else { return }
            do {
                var pulledName = ""
                var pulledStars = 1
                try self.gameScene.performPreparationMutation { snap, rng in
                    let id = "unit_\(snap.roster.count + 1)_\(snap.commitSequence)"
                    let res = try RecruitmentSystem.pullUnit(roleFilter: filter, unitId: id, snapshot: &snap, rng: &rng)
                    pulledName = res.unit.name
                    pulledStars = res.unit.stars
                }
                self.preparationOverlay.configure(with: self.gameScene.snapshot)
                let stars = String(repeating: "★", count: pulledStars)
                self.preparationOverlay.showStatus("Rekrutan baru: \(pulledName) \(stars)")
            } catch {
                self.preparationOverlay.showStatus(error.localizedDescription, isError: true)
            }
        }

        preparationOverlay.onUpgradeFacility = { [weak self] facility in
            guard let self else { return }
            do {
                try self.gameScene.performPreparationMutation { snap, _ in
                    try FortressEconomySystem.upgradeFacility(facility, snapshot: &snap)
                }
                self.preparationOverlay.configure(with: self.gameScene.snapshot)
                self.preparationOverlay.showStatus("\(facility.displayName) ditingkatkan!")
            } catch {
                self.preparationOverlay.showStatus(error.localizedDescription, isError: true)
            }
        }

        preparationOverlay.onHealUnit = { [weak self] unitId in
            guard let self else { return }
            do {
                try self.gameScene.performPreparationMutation { snap, _ in
                    try FortressEconomySystem.healAndRestUnit(unitId: unitId, useFiberIfAvailable: true, snapshot: &snap)
                }
                self.preparationOverlay.configure(with: self.gameScene.snapshot)
                self.preparationOverlay.showStatus("Unit dipulihkan di Rumah Sakit Lapangan.")
            } catch {
                self.preparationOverlay.showStatus(error.localizedDescription, isError: true)
            }
        }

        preparationOverlay.onTrainUnit = { [weak self] unitId in
            guard let self else { return }
            do {
                try self.gameScene.trainUnit(unitId: unitId)
                self.preparationOverlay.configure(with: self.gameScene.snapshot)
                self.preparationOverlay.showStatus("Latihan berhasil! (+1 ATK & +1 HP)")
            } catch {
                self.preparationOverlay.showStatus(error.localizedDescription, isError: true)
            }
        }

        preparationOverlay.onCycleEquipment = { [weak self] unitId, slot in
            guard let self else { return }
            self.gameScene.cycleEquipment(unitId: unitId, slot: slot)
            self.preparationOverlay.configure(with: self.gameScene.snapshot)
            self.preparationOverlay.showStatus("Perlengkapan diperbarui.")
        }

        // Memorial Overlay Callback
        memorialOverlay.onClose = { [weak self] in
            self?.memorialOverlay.isHidden = true
        }

        // Event Card Overlay Callback
        eventCardOverlay.onSelectChoice = { [weak self] choice in
            guard let self else { return }
            self.gameScene.chooseEventCardOption(choice)
            self.eventCardOverlay.isHidden = true
            self.preparationOverlay.configure(with: self.gameScene.snapshot)
            self.preparationOverlay.showStatus("Keputusan tercatat: \(choice.label)")
        }
    }

    private func showPreparationOverlay() {
        preparationOverlay.configure(with: gameScene.snapshot)
        preparationOverlay.isHidden = false
    }

    private func configureButton(_ button: UIButton, title: String) {
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 12, weight: .bold)
        button.layer.cornerRadius = 8
        button.layer.borderWidth = 1.4
        button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
    }

    // MARK: - Actions

    @objc private func didTapOpenPreparation() {
        gameScene.openPreparation()
    }

    @objc private func didTapResumeSession() {
        guard let loaded = pendingLoadedSave else { return }
        pendingLoadedSave = nil
        resumeBanner.isHidden = true
        gameScene.applyLoadedSnapshot(loaded)
        if loaded.snapshot.appContext.activeScreen == .preparation {
            showPreparationOverlay()
        }
        if let card = loaded.snapshot.pendingEventCard {
            eventCardOverlay.configure(with: card)
            eventCardOverlay.isHidden = false
        }
    }

    @objc private func didTapDismissResume() {
        pendingLoadedSave = nil
        resumeBanner.isHidden = true
        gameScene.persistSnapshot()
    }

    @objc private func didTapUndo() {
        gameScene.cancelLastMove()
    }

    @objc private func didTapMarkOrder() {
        gameScene.toggleCommanderOrder(.markPriority)
    }

    @objc private func didTapConfirm() {
        gameScene.confirmPendingAction()
    }

    @objc private func didTapEndTurn() {
        gameScene.endPlayerTurn()
    }

    // MARK: - GameSceneHUDDelegate

    func gameScene(_ scene: GameScene, didUpdateHUD state: TacticalHUDState) {
        waveLabel.text = "Gelombang \(state.waveNumber) · Putaran \(state.turnNumber)"
        phaseLabel.text = state.turnPhase.displayName.uppercased()
        resourcesLabel.text = "GERBANG \(state.gateHp)/\(state.gateMaxHp)  •  \(state.coins) KOIN"

        // Status tegas untuk Batalkan Gerak (redup netral bila belum ada langkah gerak)
        undoButton.isEnabled = state.canUndoMove
        if state.canUndoMove {
            undoButton.backgroundColor = ColorPalette.safe.withAlphaComponent(0.18)
            undoButton.setTitleColor(ColorPalette.safe, for: .normal)
            undoButton.layer.borderColor = ColorPalette.safe.cgColor
            undoButton.alpha = 1.0
        } else {
            undoButton.backgroundColor = ColorPalette.panelSurface
            undoButton.setTitleColor(ColorPalette.neutral, for: .normal)
            undoButton.layer.borderColor = ColorPalette.panelBorder.cgColor
            undoButton.alpha = 0.65
        }

        // Status Tandai (1)
        markOrderButton.setTitle("Tandai (\(state.commanderChargesRemaining))", for: .normal)
        markOrderButton.isEnabled = state.commanderChargesRemaining > 0
        if state.commanderChargesRemaining <= 0 {
            markOrderButton.backgroundColor = ColorPalette.panelSurface
            markOrderButton.setTitleColor(ColorPalette.neutral, for: .normal)
            markOrderButton.layer.borderColor = ColorPalette.panelBorder.cgColor
            markOrderButton.alpha = 0.60
        } else if state.activeCommanderOrder == .markPriority {
            markOrderButton.backgroundColor = ColorPalette.tactical.withAlphaComponent(0.32)
            markOrderButton.setTitleColor(ColorPalette.textPrimary, for: .normal)
            markOrderButton.layer.borderColor = ColorPalette.tactical.cgColor
            markOrderButton.alpha = 1.0
        } else {
            markOrderButton.backgroundColor = ColorPalette.panelSurface
            markOrderButton.setTitleColor(ColorPalette.tactical, for: .normal)
            markOrderButton.layer.borderColor = ColorPalette.tactical.cgColor
            markOrderButton.alpha = 1.0
        }

        // Status Konfirmasi (abu-abu netral saat belum ada target terkunci!)
        confirmButton.isEnabled = state.hasPreview
        if state.hasPreview {
            confirmButton.backgroundColor = ColorPalette.commander
            confirmButton.setTitleColor(ColorPalette.background, for: .normal)
            confirmButton.layer.borderColor = ColorPalette.commander.cgColor
            confirmButton.alpha = 1.0
        } else {
            confirmButton.backgroundColor = ColorPalette.panelBorder.withAlphaComponent(0.55)
            confirmButton.setTitleColor(ColorPalette.neutral, for: .normal)
            confirmButton.layer.borderColor = ColorPalette.neutral.withAlphaComponent(0.5).cgColor
            confirmButton.alpha = 0.85
        }

        previewLabel.text = state.previewText
        previewLabel.textColor = state.hasPreview || state.activeCommanderOrder != nil
            ? ColorPalette.textPrimary
            : ColorPalette.textSecondary

        // Panduan lembut 1 baris pada Gelombang 1 Putaran 1
        if let banner = state.onboardingBannerText {
            onboardingLabel.text = banner
            onboardingPill.isHidden = false
        } else {
            onboardingPill.isHidden = true
        }

        // Kartu info aktor ramping di sisi berlawanan target
        if let card = state.infoCard {
            infoTitleLabel.text = card.title
            infoSubtitleLabel.text = card.subtitle
            infoSubtitleLabel.textColor = card.isEnemy ? ColorPalette.danger : ColorPalette.tactical
            infoStatsLabel.text = card.statsLine
            infoAbilityLabel.text = card.abilityLine
            infoCard.layer.borderColor = (card.isEnemy ? ColorPalette.danger : ColorPalette.tactical).withAlphaComponent(0.75).cgColor
            infoLeadingConstraint.isActive = card.showOnLeadingSide
            infoTrailingConstraint.isActive = !card.showOnLeadingSide
            infoCard.isHidden = false
        } else {
            infoCard.isHidden = true
        }
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        .landscape
    }

    override var prefersStatusBarHidden: Bool {
        true
    }
}
