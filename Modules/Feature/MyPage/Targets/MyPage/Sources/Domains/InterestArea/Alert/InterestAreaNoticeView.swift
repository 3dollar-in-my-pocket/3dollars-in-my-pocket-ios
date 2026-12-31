import UIKit

import Common
import DesignSystem

import SnapKit

final class InterestAreaNoticeView: BaseView {
    let actionButton: UIButton = {
        let button = UIButton()
        button.titleLabel?.font = Fonts.bold.font(size: 13)
        button.setTitleColor(Colors.mainRed.color, for: .normal)
        button.setTitle(Strings.InterestAreaAlert.Notice.Push.action, for: .normal)
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        return button
    }()

    private let contentStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.spacing = 12
        return stackView
    }()

    private let textStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 4
        return stackView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.bold.font(size: 13)
        label.textColor = Colors.gray100.color
        label.numberOfLines = 0
        return label
    }()

    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        return label
    }()

    override func setup() {
        layer.cornerRadius = 12
        layer.masksToBounds = true
        addSubview(contentStackView)
        contentStackView.addArrangedSubview(textStackView)
        contentStackView.addArrangedSubview(actionButton)
        textStackView.addArrangedSubview(titleLabel)
        textStackView.addArrangedSubview(descriptionLabel)
    }

    override func bindConstraints() {
        contentStackView.snp.makeConstraints {
            $0.leading.trailing.equalToSuperview().inset(14)
            $0.top.bottom.equalToSuperview().inset(12)
        }
    }

    func bind(_ notice: InterestAreaAlertViewData.Notice) {
        switch notice {
        case .signin:
            bindInformation(
                title: Strings.InterestAreaAlert.Notice.Signin.title,
                description: Strings.InterestAreaAlert.Notice.Signin.description
            )
        case .sameArea(let neighborhood):
            bindInformation(
                title: Strings.InterestAreaAlert.Notice.SameArea.title(neighborhood),
                description: Strings.InterestAreaAlert.Notice.SameArea.description
            )
        case .pushDenied:
            bindPushDenied()
        }
    }

    private func bindInformation(title: String, description: String) {
        backgroundColor = Colors.gray10.color
        titleLabel.text = title
        titleLabel.isHidden = false
        descriptionLabel.text = description
        descriptionLabel.font = Fonts.regular.font(size: 12)
        descriptionLabel.textColor = Colors.gray60.color
        actionButton.isHidden = true
    }

    private func bindPushDenied() {
        backgroundColor = Colors.pink100.color
        titleLabel.isHidden = true
        descriptionLabel.text = Strings.InterestAreaAlert.Notice.Push.description
        descriptionLabel.font = Fonts.regular.font(size: 13)
        descriptionLabel.textColor = Colors.gray70.color
        actionButton.isHidden = false
    }
}
