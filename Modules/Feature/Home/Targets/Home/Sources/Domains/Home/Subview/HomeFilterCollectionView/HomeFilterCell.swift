import UIKit

import Common
import DesignSystem
import Model

import Kingfisher
import SnapKit

final class HomeFilterCell: BaseCollectionViewCell {
    enum Layout {
        static let leadingMargin: CGFloat = 10
        static let stackViewSpacing: CGFloat = 4
        static let trailingMargin: CGFloat = 10
        static let height: CGFloat = 34
        static let labelHeight: CGFloat = 20
        static let defaultIconSize: CGFloat = 20
        static let closeButtonSize: CGFloat = 14
        static let font = Fonts.semiBold.font(size: 14)

        static func size(for chip: SDChip) -> CGSize {
            sizingCell.bind(chip: chip)
            return measureSizingCell()
        }

        static func size(for button: SDButton) -> CGSize {
            sizingCell.bind(button: button, surface: nil)
            return measureSizingCell()
        }

        static func sizeForSelectedCategory(chip: SDChip, current: HomeFilterCurrentCategory?) -> CGSize {
            sizingCell.bindSelectedCategory(chip: chip, current: current, onClose: {})
            return measureSizingCell()
        }

        static func selectedCategoryFont(current: HomeFilterCurrentCategory?) -> UIFont {
            guard let fontSize = current?.fontSize, let fontWeight = current?.fontWeight else { return font }
            return font.sdFont(size: CGFloat(fontSize), cssWeight: fontWeight)
        }

        private static let sizingCell = HomeFilterCell()

        private static func measureSizingCell() -> CGSize {
            sizingCell.setNeedsLayout()
            sizingCell.layoutIfNeeded()
            let fittingSize = sizingCell.contentView.systemLayoutSizeFitting(
                CGSize(width: CGFloat.greatestFiniteMagnitude, height: height),
                withHorizontalFittingPriority: .fittingSizeLevel,
                verticalFittingPriority: .required
            )
            return CGSize(width: ceil(fittingSize.width), height: height)
        }
    }

    private let stackView: UIStackView = {
        let stackView = UIStackView()
        stackView.spacing = Layout.stackViewSpacing
        stackView.axis = .horizontal
        stackView.alignment = .center
        return stackView
    }()

    private let iconImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = Layout.font
        label.textColor = Colors.gray70.color
        return label
    }()

    private let closeButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(Icons.close.image.withRenderingMode(.alwaysTemplate), for: .normal)
        button.isHidden = true
        return button
    }()

    private var iconWidthConstraint: Constraint?
    private var iconHeightConstraint: Constraint?
    private var onClose: (() -> Void)?

    override func prepareForReuse() {
        super.prepareForReuse()

        iconImageView.kf.cancelDownloadTask()
        iconImageView.image = nil
        iconImageView.isHidden = false
        titleLabel.text = nil
        titleLabel.attributedText = nil
        layer.borderColor = nil
        layer.borderWidth = 0
        layer.cornerRadius = 10
        backgroundColor = nil
        closeButton.isHidden = true
        onClose = nil
    }

    override func setup() {
        layer.cornerRadius = 10
        layer.masksToBounds = true

        stackView.addArrangedSubview(iconImageView)
        stackView.addArrangedSubview(titleLabel)
        stackView.addArrangedSubview(closeButton)

        iconImageView.snp.makeConstraints {
            iconWidthConstraint = $0.width.equalTo(Layout.defaultIconSize).constraint
            iconHeightConstraint = $0.height.equalTo(Layout.defaultIconSize).constraint
        }

        titleLabel.snp.makeConstraints {
            $0.height.equalTo(Layout.labelHeight)
        }

        closeButton.snp.makeConstraints {
            $0.size.equalTo(Layout.closeButtonSize)
        }

        closeButton.addAction(UIAction { [weak self] _ in
            self?.onClose?()
        }, for: .touchUpInside)

        contentView.addSubview(stackView)
        stackView.snp.makeConstraints {
            $0.leading.equalToSuperview().offset(Layout.leadingMargin)
            $0.trailing.equalToSuperview().offset(-Layout.trailingMargin)
            $0.centerY.equalToSuperview()
        }
    }

    func bind(chip: SDChip) {
        titleLabel.font = Layout.font
        closeButton.isHidden = true
        applyImage(chip.image)
        titleLabel.setSDText(chip.text)

        if let style = chip.style {
            backgroundColor = UIColor(hex: style.backgroundColor)
            if let border = style.border {
                layer.borderColor = UIColor(hex: border.color)?.cgColor
                layer.borderWidth = border.width
            }
        }
    }

    func bind(button: SDButton, surface: SDSurfaceStyle?) {
        titleLabel.font = Layout.font
        closeButton.isHidden = true
        applyImage(button.image)
        titleLabel.setSDText(button.text)
        applyBackground(
            surface: surface,
            fallbackHex: button.style.backgroundColor,
            fallbackBorder: button.style.border
        )
    }

    func bindSelectedCategory(chip: SDChip, current: HomeFilterCurrentCategory?, onClose: @escaping () -> Void) {
        titleLabel.font = Layout.selectedCategoryFont(current: current)
        applyImage(chip.image)
        titleLabel.setSDText(chip.text)

        if let current {
            if let fontColor = UIColor(hex: current.fontColor) {
                titleLabel.textColor = fontColor
                closeButton.tintColor = fontColor
            }
            setSDSurfaceStyle(current.style)
        } else {
            titleLabel.textColor = Colors.pink500.color
            backgroundColor = Colors.pink100.color
            layer.borderColor = Colors.pink500.color.cgColor
            layer.borderWidth = 1
            layer.cornerRadius = 10
            closeButton.tintColor = Colors.pink500.color
        }

        closeButton.isHidden = false
        self.onClose = onClose
    }

    private func applyImage(_ image: SDImage?) {
        guard let image, let url = URL(string: image.url) else {
            iconImageView.isHidden = true
            iconWidthConstraint?.update(offset: 0)
            iconHeightConstraint?.update(offset: 0)
            return
        }
        iconImageView.isHidden = false
        iconWidthConstraint?.update(offset: image.style.width)
        iconHeightConstraint?.update(offset: image.style.height)
        iconImageView.kf.setImage(with: url)
    }

    private func applyBackground(surface: SDSurfaceStyle?, fallbackHex: String?, fallbackBorder: SDBorder?) {
        if let surface {
            setSDSurfaceStyle(surface)
            return
        }
        if let fallbackHex, let color = UIColor(hex: fallbackHex) {
            backgroundColor = color
            if let fallbackBorder, let borderColor = UIColor(hex: fallbackBorder.color) {
                layer.borderColor = borderColor.cgColor
                layer.borderWidth = fallbackBorder.width
            }
            return
        }
        backgroundColor = Colors.systemWhite.color
        layer.borderColor = Colors.gray30.color.cgColor
        layer.borderWidth = 1
    }
}
