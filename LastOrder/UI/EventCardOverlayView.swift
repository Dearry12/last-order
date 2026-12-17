import UIKit

/// Kartu Kejadian Singkat kompak untuk layar lanskap iPhone:
/// tajuk & potret 1 baris, narasi dengan gulir internal, dan 2 tombol pilihan berdampingan.
final class EventCardOverlayView: UIView {
    var onSelectChoice: ((EventChoice) -> Void)?

    private let dimView = UIView()
    private let card = UIView()
    private let portraitIcon = UIImageView()
    private let badgeLabel = UILabel()
    private let titleLabel = UILabel()
    private let narrativeScroll = UIScrollView()
    private let narrativeLabel = UILabel()
    private let choiceAButton = UIButton(type: .system)
    private let choiceBButton = UIButton(type: .system)

    private var currentChoices: [EventChoice] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }

    func configure(with event: EventCardInstance) {
        badgeLabel.text = event.triggerBadge.uppercased()
        titleLabel.text = event.title
        narrativeLabel.text = event.narrativeText
        currentChoices = event.choices

        if event.choices.indices.contains(0) {
            let a = event.choices[0]
            choiceAButton.setTitle(a.label, for: .normal)
            choiceAButton.isHidden = false
        } else {
            choiceAButton.isHidden = true
        }

        if event.choices.indices.contains(1) {
            let b = event.choices[1]
            choiceBButton.setTitle(b.label, for: .normal)
            choiceBButton.isHidden = false
        } else {
            choiceBButton.isHidden = true
        }
    }

    private func setupUI() {
        let safe = safeAreaLayoutGuide

        dimView.translatesAutoresizingMaskIntoConstraints = false
        dimView.backgroundColor = ColorPalette.background.withAlphaComponent(0.78)
        addSubview(dimView)

        card.translatesAutoresizingMaskIntoConstraints = false
        card.backgroundColor = ColorPalette.panelSurface
        card.layer.cornerRadius = 12
        card.layer.borderWidth = 1.5
        card.layer.borderColor = ColorPalette.commander.cgColor
        addSubview(card)

        // Baris 1: Potret kompak + Badge + Tajuk
        portraitIcon.translatesAutoresizingMaskIntoConstraints = false
        portraitIcon.image = UIImage(systemName: "scroll.fill")
        portraitIcon.tintColor = ColorPalette.commander
        portraitIcon.contentMode = .scaleAspectFit
        card.addSubview(portraitIcon)

        badgeLabel.translatesAutoresizingMaskIntoConstraints = false
        badgeLabel.font = .systemFont(ofSize: 10, weight: .bold)
        badgeLabel.textColor = ColorPalette.background
        badgeLabel.backgroundColor = ColorPalette.commander
        badgeLabel.layer.cornerRadius = 4
        badgeLabel.layer.masksToBounds = true
        badgeLabel.textAlignment = .center
        card.addSubview(badgeLabel)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = .systemFont(ofSize: 15, weight: .bold)
        titleLabel.textColor = ColorPalette.textPrimary
        card.addSubview(titleLabel)

        // Narasi dengan batas gulir internal
        narrativeScroll.translatesAutoresizingMaskIntoConstraints = false
        narrativeScroll.backgroundColor = ColorPalette.background.withAlphaComponent(0.6)
        narrativeScroll.layer.cornerRadius = 8
        narrativeScroll.layer.borderColor = ColorPalette.panelBorder.cgColor
        narrativeScroll.layer.borderWidth = 1
        card.addSubview(narrativeScroll)

        narrativeLabel.translatesAutoresizingMaskIntoConstraints = false
        narrativeLabel.font = .systemFont(ofSize: 13, weight: .regular)
        narrativeLabel.textColor = ColorPalette.textPrimary
        narrativeLabel.numberOfLines = 0
        narrativeScroll.addSubview(narrativeLabel)

        // Dua tombol pilihan berdampingan kiri-kanan (tinggi >= 48 pt)
        configureChoiceButton(choiceAButton, border: ColorPalette.safe, bg: ColorPalette.safe.withAlphaComponent(0.16), fg: ColorPalette.safe)
        choiceAButton.addTarget(self, action: #selector(didTapA), for: .touchUpInside)

        configureChoiceButton(choiceBButton, border: ColorPalette.warning, bg: ColorPalette.warning.withAlphaComponent(0.16), fg: ColorPalette.warning)
        choiceBButton.addTarget(self, action: #selector(didTapB), for: .touchUpInside)

        let buttonsRow = UIStackView(arrangedSubviews: [choiceAButton, choiceBButton])
        buttonsRow.translatesAutoresizingMaskIntoConstraints = false
        buttonsRow.axis = .horizontal
        buttonsRow.spacing = 12
        buttonsRow.distribution = .fillEqually
        card.addSubview(buttonsRow)

        NSLayoutConstraint.activate([
            dimView.topAnchor.constraint(equalTo: topAnchor),
            dimView.bottomAnchor.constraint(equalTo: bottomAnchor),
            dimView.leadingAnchor.constraint(equalTo: leadingAnchor),
            dimView.trailingAnchor.constraint(equalTo: trailingAnchor),

            card.centerXAnchor.constraint(equalTo: safe.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: safe.centerYAnchor),
            card.widthAnchor.constraint(equalTo: safe.widthAnchor, multiplier: 0.78),
            card.heightAnchor.constraint(lessThanOrEqualTo: safe.heightAnchor, multiplier: 0.80),

            portraitIcon.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
            portraitIcon.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            portraitIcon.widthAnchor.constraint(equalToConstant: 26),
            portraitIcon.heightAnchor.constraint(equalToConstant: 26),

            badgeLabel.leadingAnchor.constraint(equalTo: portraitIcon.trailingAnchor, constant: 10),
            badgeLabel.centerYAnchor.constraint(equalTo: portraitIcon.centerYAnchor),
            badgeLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 82),
            badgeLabel.heightAnchor.constraint(equalToConstant: 20),

            titleLabel.leadingAnchor.constraint(equalTo: badgeLabel.trailingAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            titleLabel.centerYAnchor.constraint(equalTo: portraitIcon.centerYAnchor),

            narrativeScroll.topAnchor.constraint(equalTo: portraitIcon.bottomAnchor, constant: 12),
            narrativeScroll.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            narrativeScroll.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            narrativeScroll.heightAnchor.constraint(greaterThanOrEqualToConstant: 78),
            narrativeScroll.heightAnchor.constraint(lessThanOrEqualToConstant: 128),

            narrativeLabel.topAnchor.constraint(equalTo: narrativeScroll.contentLayoutGuide.topAnchor, constant: 10),
            narrativeLabel.bottomAnchor.constraint(equalTo: narrativeScroll.contentLayoutGuide.bottomAnchor, constant: -10),
            narrativeLabel.leadingAnchor.constraint(equalTo: narrativeScroll.contentLayoutGuide.leadingAnchor, constant: 12),
            narrativeLabel.trailingAnchor.constraint(equalTo: narrativeScroll.contentLayoutGuide.trailingAnchor, constant: -12),
            narrativeLabel.widthAnchor.constraint(equalTo: narrativeScroll.frameLayoutGuide.widthAnchor, constant: -24),

            buttonsRow.topAnchor.constraint(equalTo: narrativeScroll.bottomAnchor, constant: 14),
            buttonsRow.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            buttonsRow.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            buttonsRow.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14),
            buttonsRow.heightAnchor.constraint(greaterThanOrEqualToConstant: 48)
        ])
    }

    private func configureChoiceButton(_ button: UIButton, border: UIColor, bg: UIColor, fg: UIColor) {
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = bg
        button.setTitleColor(fg, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 12, weight: .bold)
        button.titleLabel?.numberOfLines = 2
        button.titleLabel?.textAlignment = .center
        button.layer.cornerRadius = 8
        button.layer.borderWidth = 1.4
        button.layer.borderColor = border.cgColor
        button.contentEdgeInsets = UIEdgeInsets(top: 6, left: 10, bottom: 6, right: 10)
    }

    @objc private func didTapA() {
        if currentChoices.indices.contains(0) { onSelectChoice?(currentChoices[0]) }
    }

    @objc private func didTapB() {
        if currentChoices.indices.contains(1) { onSelectChoice?(currentChoices[1]) }
    }
}
