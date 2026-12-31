import UIKit

import Common
import DesignSystem
import Model

import SnapKit

final class HomeListActionCardCell: BaseCollectionViewCell {
    enum Placement: Hashable {
        case betweenStores
        case belowEmptyCard

        var topInset: CGFloat {
            switch self {
            case .betweenStores:
                return 16
            case .belowEmptyCard:
                return 0
            }
        }

        var bottomInset: CGFloat {
            switch self {
            case .betweenStores:
                return 16
            case .belowEmptyCard:
                return 12
            }
        }

        var isBorderHidden: Bool {
            self == .belowEmptyCard
        }
    }

    enum Layout {
        static let cardHeight: CGFloat = 78
        static let horizontalMargin: CGFloat = 16
        static let horizontalPadding: CGFloat = 14
        static let iconBackgroundSize: CGFloat = 44
        static let iconSize: CGFloat = 24
        static let spacing: CGFloat = 12
        static let buttonHeight: CGFloat = 33

        static func height(placement: Placement) -> CGFloat {
            placement.topInset + cardHeight + placement.bottomInset
        }
    }

    var onTapButton: (() -> Void)?

    private let cardView: UIView = {
        let view = UIView()
        view.layer.cornerRadius = 16
        view.layer.masksToBounds = true
        return view
    }()

    private let iconBackgroundView: UIView = {
        let view = UIView()
        view.backgroundColor = Colors.systemWhite.color
        view.layer.cornerRadius = Layout.iconBackgroundSize / 2
        view.layer.masksToBounds = true
        return view
    }()

    private let iconImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private let textStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 2
        return stackView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.bold.font(size: 14)
        return label
    }()

    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.regular.font(size: 12)
        return label
    }()

    private let actionButton: UIButton = {
        let button = UIButton()
        button.titleLabel?.font = Fonts.bold.font(size: 12)
        button.contentEdgeInsets = .init(top: 0, left: 14, bottom: 0, right: 14)
        button.layer.cornerRadius = Layout.buttonHeight / 2
        button.layer.masksToBounds = true
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        return button
    }()

    private let bottomBorderView: UIView = {
        let view = UIView()
        view.backgroundColor = Colors.gray10.color
        return view
    }()

    override func setup() {
        contentView.addSubViews([cardView, bottomBorderView])
        cardView.addSubViews([iconBackgroundView, textStackView, actionButton])
        iconBackgroundView.addSubview(iconImageView)
        textStackView.addArrangedSubview(titleLabel)
        textStackView.addArrangedSubview(descriptionLabel)

        actionButton.addAction(UIAction { [weak self] _ in
            self?.onTapButton?()
        }, for: .touchUpInside)
    }

    override func bindConstraints() {
        cardView.snp.makeConstraints {
            $0.top.equalToSuperview().offset(Placement.betweenStores.topInset)
            $0.leading.trailing.equalToSuperview().inset(Layout.horizontalMargin)
            $0.height.equalTo(Layout.cardHeight)
        }

        iconBackgroundView.snp.makeConstraints {
            $0.leading.equalToSuperview().offset(Layout.horizontalPadding)
            $0.centerY.equalToSuperview()
            $0.size.equalTo(Layout.iconBackgroundSize)
        }

        iconImageView.snp.makeConstraints {
            $0.center.equalToSuperview()
            $0.width.height.equalTo(Layout.iconSize)
        }

        textStackView.snp.makeConstraints {
            $0.leading.equalTo(iconBackgroundView.snp.trailing).offset(Layout.spacing)
            $0.trailing.lessThanOrEqualTo(actionButton.snp.leading).offset(-Layout.spacing)
            $0.centerY.equalToSuperview()
        }

        actionButton.snp.makeConstraints {
            $0.trailing.equalToSuperview().offset(-Layout.horizontalPadding)
            $0.centerY.equalToSuperview()
            $0.height.equalTo(Layout.buttonHeight)
        }

        bottomBorderView.snp.makeConstraints {
            $0.leading.trailing.bottom.equalToSuperview()
            $0.height.equalTo(1)
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        iconImageView.clear()
        actionButton.clear()
        onTapButton = nil
    }

    func bind(_ card: HomeListActionCardResponse, placement: Placement) {
        cardView.backgroundColor = UIColor(hex: card.style.backgroundColor)
        cardView.layer.borderColor = card.style.border.flatMap { UIColor(hex: $0.color)?.cgColor }
        cardView.layer.borderWidth = card.style.border.map { CGFloat($0.width) } ?? 0
        cardView.snp.updateConstraints {
            $0.top.equalToSuperview().offset(placement.topInset)
        }
        bottomBorderView.isHidden = placement.isBorderHidden

        bindIcon(card.image)
        titleLabel.setSDText(card.title, customFont: Fonts.bold.font(size: 14))
        descriptionLabel.setSDText(card.description, customFont: Fonts.regular.font(size: 12))
        descriptionLabel.isHidden = card.description == nil

        actionButton.setSDButton(card.button)
        if card.button.image == nil {
            actionButton.titleEdgeInsets = .zero
        }
    }

    private func bindIcon(_ image: SDImage) {
        iconImageView.setImage(urlString: image.url)
        iconImageView.alpha = image.style.alpha
        iconImageView.snp.updateConstraints {
            $0.width.equalTo(image.style.width)
            $0.height.equalTo(image.style.height)
        }
    }
}
