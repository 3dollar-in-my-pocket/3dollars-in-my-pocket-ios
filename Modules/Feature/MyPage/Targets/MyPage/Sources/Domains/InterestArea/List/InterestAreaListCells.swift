import UIKit

import Common
import DesignSystem

import SnapKit

final class InterestAreaHeaderCell: BaseCollectionViewCell {
    enum Layout {
        static let height: CGFloat = 84
    }

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.bold.font(size: 16)
        label.textColor = Colors.systemWhite.color
        label.text = Strings.InterestAreaList.Header.title
        return label
    }()

    private let countLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.bold.font(size: 16)
        label.textColor = Colors.mainRed.color
        return label
    }()

    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.regular.font(size: 13)
        label.textColor = Colors.gray50.color
        label.text = Strings.InterestAreaList.Header.description
        return label
    }()

    override func setup() {
        contentView.addSubViews([titleLabel, countLabel, descriptionLabel])
    }

    override func bindConstraints() {
        titleLabel.snp.makeConstraints {
            $0.top.equalToSuperview().offset(24)
            $0.leading.equalToSuperview().offset(20)
        }

        countLabel.snp.makeConstraints {
            $0.leading.equalTo(titleLabel.snp.trailing).offset(6)
            $0.centerY.equalTo(titleLabel)
        }

        descriptionLabel.snp.makeConstraints {
            $0.top.equalTo(titleLabel.snp.bottom).offset(4)
            $0.leading.equalTo(titleLabel)
            $0.trailing.lessThanOrEqualToSuperview().offset(-20)
        }
    }

    func bind(countText: String) {
        countLabel.text = countText
    }
}

final class InterestAreaCell: BaseCollectionViewCell {
    enum Layout {
        static let height: CGFloat = 78
        static let bottomSpacing: CGFloat = 8
    }

    var onTapDelete: (() -> Void)?

    private let containerView: UIView = {
        let view = UIView()
        view.backgroundColor = Colors.gray95.color
        view.layer.cornerRadius = 12
        view.layer.masksToBounds = true
        return view
    }()

    private let textStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 2
        return stackView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.bold.font(size: 16)
        label.textColor = Colors.systemWhite.color
        return label
    }()

    private let snackLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.regular.font(size: 12)
        label.textColor = Colors.gray50.color
        return label
    }()

    private let deleteButton: UIButton = {
        let button = UIButton()
        button.backgroundColor = Colors.gray80.color
        button.layer.cornerRadius = 8
        button.layer.masksToBounds = true
        button.titleLabel?.font = Fonts.medium.font(size: 13)
        button.setTitleColor(Colors.systemWhite.color, for: .normal)
        button.setTitle(Strings.InterestAreaList.delete, for: .normal)
        return button
    }()

    override func setup() {
        contentView.addSubview(containerView)
        containerView.addSubViews([textStackView, deleteButton])
        textStackView.addArrangedSubview(titleLabel)
        textStackView.addArrangedSubview(snackLabel)

        deleteButton.addAction(UIAction { [weak self] _ in
            self?.onTapDelete?()
        }, for: .touchUpInside)
    }

    override func bindConstraints() {
        containerView.snp.makeConstraints {
            $0.top.equalToSuperview()
            $0.leading.trailing.equalToSuperview().inset(20)
            $0.bottom.equalToSuperview().offset(-Layout.bottomSpacing)
        }

        textStackView.snp.makeConstraints {
            $0.leading.equalToSuperview().offset(16)
            $0.centerY.equalToSuperview()
            $0.trailing.lessThanOrEqualTo(deleteButton.snp.leading).offset(-12)
        }

        deleteButton.snp.makeConstraints {
            $0.trailing.equalToSuperview().offset(-12)
            $0.centerY.equalToSuperview()
            $0.width.equalTo(48)
            $0.height.equalTo(30)
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        onTapDelete = nil
    }

    func bind(_ viewData: InterestAreaItemViewData) {
        titleLabel.text = viewData.title
        snackLabel.text = viewData.snackText
        snackLabel.isHidden = viewData.snackText == nil
    }
}

final class InterestAreaEmptyCell: BaseCollectionViewCell {
    enum Layout {
        static let height: CGFloat = 151
        static let bottomSpacing: CGFloat = 8
    }

    private let containerView: UIView = {
        let view = UIView()
        view.backgroundColor = Colors.gray95.color
        view.layer.cornerRadius = 12
        view.layer.masksToBounds = true
        return view
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.bold.font(size: 15)
        label.textColor = Colors.systemWhite.color
        label.textAlignment = .center
        label.text = Strings.InterestAreaList.Empty.title
        return label
    }()

    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.regular.font(size: 13)
        label.textColor = Colors.gray50.color
        label.textAlignment = .center
        label.numberOfLines = 2
        label.text = Strings.InterestAreaList.Empty.description
        return label
    }()

    override func setup() {
        contentView.addSubview(containerView)
        containerView.addSubViews([titleLabel, descriptionLabel])
    }

    override func bindConstraints() {
        containerView.snp.makeConstraints {
            $0.top.equalToSuperview()
            $0.leading.trailing.equalToSuperview().inset(20)
            $0.bottom.equalToSuperview().offset(-Layout.bottomSpacing)
        }

        titleLabel.snp.makeConstraints {
            $0.leading.trailing.equalToSuperview().inset(16)
            $0.bottom.equalTo(containerView.snp.centerY).offset(-3)
        }

        descriptionLabel.snp.makeConstraints {
            $0.leading.trailing.equalTo(titleLabel)
            $0.top.equalTo(containerView.snp.centerY).offset(3)
        }
    }
}

final class InterestAreaFooterCell: BaseCollectionViewCell {
    enum Layout {
        static let height: CGFloat = 28
    }

    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.regular.font(size: 12)
        label.textColor = Colors.gray40.color
        label.numberOfLines = 1
        label.text = Strings.InterestAreaList.footer
        return label
    }()

    override func setup() {
        contentView.addSubview(descriptionLabel)
    }

    override func bindConstraints() {
        descriptionLabel.snp.makeConstraints {
            $0.top.equalToSuperview().offset(4)
            $0.leading.trailing.equalToSuperview().inset(20)
        }
    }
}
