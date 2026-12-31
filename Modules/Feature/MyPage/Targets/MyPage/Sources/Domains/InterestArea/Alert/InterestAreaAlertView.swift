import UIKit
import Combine

import Common
import DesignSystem

import SnapKit

final class InterestAreaAlertView: BaseView {
    enum Layout {
        static let horizontalMargin: CGFloat = 24
        static let topMargin: CGFloat = 24
        static let bottomMargin: CGFloat = 16
        static let sectionSpacing: CGFloat = 20
        static let labelSpacing: CGFloat = 8
        static let chipSpacing: CGFloat = 8
    }

    let didTapSnackChip = PassthroughSubject<InterestAreaSnackChipKind, Never>()
    let didTapRadiusChip = PassthroughSubject<Int, Never>()
    let didTapTurnOnPush = PassthroughSubject<Void, Never>()

    let scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = false
        scrollView.contentInsetAdjustmentBehavior = .never
        return scrollView
    }()

    let closeButton: UIButton = {
        let button = UIButton()
        button.setImage(Icons.close.image.withRenderingMode(.alwaysTemplate), for: .normal)
        button.tintColor = Colors.gray70.color
        button.accessibilityLabel = "닫기"
        return button
    }()

    let changeLocationButton: UIButton = {
        let button = UIButton()
        button.setTitle(Strings.InterestAreaAlert.Location.change, for: .normal)
        button.setTitleColor(Colors.mainRed.color, for: .normal)
        button.titleLabel?.font = Fonts.medium.font(size: 13)
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        return button
    }()

    let saveButton = Button.Normal(size: .medium)

    private let handleBar = HandleBar()

    private let contentStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = Layout.sectionSpacing
        return stackView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.bold.font(size: 18)
        label.textColor = Colors.gray100.color
        label.text = Strings.InterestAreaAlert.title
        label.numberOfLines = 0
        return label
    }()

    private let descriptionLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.regular.font(size: 13)
        label.textColor = Colors.gray60.color
        label.numberOfLines = 0
        return label
    }()

    private let mapView = InterestAreaMapView()

    private let locationLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.bold.font(size: 14)
        label.textColor = Colors.gray100.color
        return label
    }()

    private let snackChipRow = ChipRowView()
    private let radiusChipRow = ChipRowView()

    private let noticeStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = Layout.labelSpacing
        return stackView
    }()

    private var viewData: InterestAreaAlertViewData?

    override func setup() {
        backgroundColor = Colors.systemWhite.color
        addSubViews([scrollView, handleBar])
        scrollView.addSubview(contentStackView)

        contentStackView.addArrangedSubview(createHeaderView())
        contentStackView.addArrangedSubview(createSection(
            title: Strings.InterestAreaAlert.Location.title,
            contents: [mapView, createLocationRow()]
        ))
        contentStackView.addArrangedSubview(createSection(
            title: Strings.InterestAreaAlert.Snack.title,
            contents: [snackChipRow]
        ))
        contentStackView.addArrangedSubview(createSection(
            title: Strings.InterestAreaAlert.Radius.title,
            contents: [radiusChipRow]
        ))
        contentStackView.addArrangedSubview(noticeStackView)
        contentStackView.addArrangedSubview(saveButton)
    }

    override func bindConstraints() {
        handleBar.snp.makeConstraints {
            $0.top.centerX.equalToSuperview()
            $0.width.equalToSuperview()
        }

        scrollView.snp.makeConstraints {
            $0.top.bottom.equalToSuperview()
            $0.leading.trailing.equalTo(safeAreaLayoutGuide)
        }

        contentStackView.snp.makeConstraints {
            $0.top.equalToSuperview().offset(Layout.topMargin)
            $0.bottom.equalToSuperview().offset(-Layout.bottomMargin)
            $0.leading.trailing.equalToSuperview().inset(Layout.horizontalMargin)
            $0.width.equalToSuperview().offset(-Layout.horizontalMargin * 2)
        }
    }

    func contentHeight() -> CGFloat {
        let width = scrollView.bounds.width - Layout.horizontalMargin * 2
        let contentSize = contentStackView.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        return Layout.topMargin + contentSize.height + Layout.bottomMargin
    }

    func bind(_ viewData: InterestAreaAlertViewData) {
        let previous = self.viewData
        self.viewData = viewData

        descriptionLabel.text = viewData.description
        mapView.bind(location: viewData.location, radiusMeters: viewData.radiusMeters)
        locationLabel.text = viewData.locationText
        saveButton.text = viewData.buttonTitle
        saveButton.isEnabled = viewData.isButtonEnabled
        contentStackView.isUserInteractionEnabled = viewData.isEditable

        if previous?.snackChips != viewData.snackChips {
            bindSnackChips(viewData.snackChips)
        }
        if previous?.radiusChips != viewData.radiusChips {
            bindRadiusChips(viewData.radiusChips)
        }
        if previous?.notices != viewData.notices {
            bindNotices(viewData.notices)
        }
    }

    private func bindSnackChips(_ chips: [InterestAreaAlertViewData.SnackChip]) {
        snackChipRow.bind(chips.map { chip in
            ChipRowView.Item(title: chip.title, isSelected: chip.isSelected) { [weak self] in
                self?.didTapSnackChip.send(chip.kind)
            }
        })
    }

    private func bindRadiusChips(_ chips: [InterestAreaAlertViewData.RadiusChip]) {
        radiusChipRow.bind(chips.map { chip in
            ChipRowView.Item(title: chip.title, isSelected: chip.isSelected) { [weak self] in
                self?.didTapRadiusChip.send(chip.meters)
            }
        })
    }

    private func bindNotices(_ notices: [InterestAreaAlertViewData.Notice]) {
        noticeStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        noticeStackView.isHidden = notices.isEmpty
        notices.forEach { notice in
            let noticeView = InterestAreaNoticeView()
            noticeView.bind(notice)
            noticeView.actionButton.addAction(UIAction { [weak self] _ in
                self?.didTapTurnOnPush.send(())
            }, for: .touchUpInside)
            noticeStackView.addArrangedSubview(noticeView)
        }
    }

    private func createHeaderView() -> UIView {
        let textStackView = UIStackView(arrangedSubviews: [titleLabel, descriptionLabel])
        textStackView.axis = .vertical
        textStackView.spacing = 4

        let headerStackView = UIStackView(arrangedSubviews: [textStackView, closeButton])
        headerStackView.axis = .horizontal
        headerStackView.alignment = .top
        headerStackView.spacing = 12
        closeButton.snp.makeConstraints {
            $0.size.equalTo(24)
        }
        return headerStackView
    }

    private func createLocationRow() -> UIView {
        let stackView = UIStackView(arrangedSubviews: [locationLabel, changeLocationButton])
        stackView.axis = .horizontal
        stackView.spacing = 8
        changeLocationButton.snp.makeConstraints {
            $0.height.equalTo(20)
        }
        return stackView
    }

    private func createSection(title: String, contents: [UIView]) -> UIView {
        let label = UILabel()
        label.font = Fonts.bold.font(size: 13)
        label.textColor = Colors.gray70.color
        label.text = title

        let stackView = UIStackView(arrangedSubviews: [label] + contents)
        stackView.axis = .vertical
        stackView.spacing = Layout.labelSpacing
        return stackView
    }
}

private final class ChipRowView: BaseView {
    struct Item {
        let title: String
        let isSelected: Bool
        let onTap: () -> Void
    }

    private let scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.clipsToBounds = false
        return scrollView
    }()

    private let stackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .horizontal
        stackView.spacing = InterestAreaAlertView.Layout.chipSpacing
        return stackView
    }()

    override func setup() {
        addSubview(scrollView)
        scrollView.addSubview(stackView)
    }

    override func bindConstraints() {
        scrollView.snp.makeConstraints {
            $0.edges.equalToSuperview()
        }

        stackView.snp.makeConstraints {
            $0.edges.equalToSuperview()
            $0.height.equalToSuperview()
        }

        snp.makeConstraints {
            $0.height.equalTo(Chip.Layout.size(style: .outline, text: "", showsIcon: false).height)
        }
    }

    func bind(_ items: [Item]) {
        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        items.forEach { stackView.addArrangedSubview(ChipControl(item: $0)) }
    }
}

private final class ChipControl: UIControl {
    init(item: ChipRowView.Item) {
        super.init(frame: .zero)

        let chip = Chip(style: .outline, text: item.title)
        chip.isOn = item.isSelected
        chip.isUserInteractionEnabled = false
        addSubview(chip)
        chip.snp.makeConstraints {
            $0.edges.equalToSuperview()
        }

        isAccessibilityElement = true
        accessibilityLabel = item.title
        accessibilityTraits = item.isSelected ? [.button, .selected] : .button
        addAction(UIAction { _ in item.onTap() }, for: .touchUpInside)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
