import UIKit
import Combine

import Common
import DesignSystem
import Model
import Log

import PanModal

final class AddressConfirmBottomSheetViewController: BaseViewController {
    enum Layout {
        static func calculateHeight(viewModel: AddressConfirmBottomSheetViewModel) -> CGFloat {
            let defaultHeight: CGFloat = 246
            let stackViewHeight = calculateStoreListHeight(stores: viewModel.output.stores)
            
            return defaultHeight + stackViewHeight
        }
        
        static func calculateStoreListHeight(stores: [StoreWithExtraResponse]) -> CGFloat {
            var containerHeight: CGFloat = 52
            let maxRow = 3
            let row = min(maxRow, stores.count)
            containerHeight += StoreRowView.Layout.height * CGFloat(row)
            let rowSpacing: CGFloat = 3
            containerHeight += CGFloat(row - 1) * rowSpacing
            
            if stores.count > maxRow {
                let moreStoresLabelHeight: CGFloat = 17
                containerHeight += moreStoresLabelHeight
            }
            
            return containerHeight
        }
    }
    
    override var screenName: ScreenName {
        return viewModel.output.screen
    }
    
    private let viewModel: AddressConfirmBottomSheetViewModel
    var onDismissed: (() -> Void)?

    private let closeButton: UIButton = {
        var config = UIButton.Configuration.plain()
        config.image = Assets.iconClose.image
        let button = UIButton(configuration: config)
        return button
    }()
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.semiBold.font(size: 20)
        label.textColor = Colors.gray100.color
        label.numberOfLines = 2
        label.textAlignment = .left
        return label
    }()
    
    private let storeListContainer: UIView = {
        let view = UIView()
        view.layer.cornerRadius = 16
        view.layer.borderWidth = 1
        view.layer.borderColor = Colors.gray20.color.cgColor
        return view
    }()
    
    private let storeListTitleLabel: UILabel = {
        let label = UILabel()
        label.text = Strings.AddressConfirmBottomSheet.nearStore
        label.font = Fonts.bold.font(size: 12)
        label.textColor = Colors.gray80.color
        return label
    }()
    
    private let storeListStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 3
        stack.alignment = .fill
        return stack
    }()
    
    private let addressLabel: PaddingLabel = {
        let label = PaddingLabel(topInset: 12, bottomInset: 12, leftInset: 12, rightInset: 12)
        label.font = Fonts.bold.font(size: 16)
        label.textColor = Colors.gray70.color
        label.backgroundColor = Colors.gray10.color
        label.layer.cornerRadius = 12
        label.layer.masksToBounds = true
        label.textAlignment = .center
        label.lineBreakMode = .byTruncatingHead
        return label
    }()
    
    private let confirmButton = Button.Normal(size: .medium, text: Strings.AddressConfirmBottomSheet.confirmButton)

    init(viewModel: AddressConfirmBottomSheetViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        bind()
    }
    
    private func setupUI() {
        view.backgroundColor = Colors.systemWhite.color
        view.addSubViews([
            titleLabel,
            closeButton,
            storeListContainer,
            addressLabel,
            confirmButton
        ])
        storeListContainer.addSubViews([
            storeListTitleLabel,
            storeListStackView
        ])
        
        titleLabel.snp.makeConstraints {
            $0.leading.equalToSuperview().offset(20)
            $0.top.equalToSuperview().offset(26)
            $0.trailing.lessThanOrEqualTo(closeButton.snp.leading).offset(-20)
        }
        
        closeButton.snp.makeConstraints {
            $0.trailing.equalToSuperview().offset(-20)
            $0.top.equalToSuperview().offset(26)
            $0.width.height.equalTo(30)
        }
        
        storeListContainer.snp.makeConstraints {
            $0.top.equalTo(titleLabel.snp.bottom).offset(8)
            $0.leading.trailing.equalToSuperview().inset(20)
            $0.height.equalTo(Layout.calculateStoreListHeight(stores: viewModel.output.stores))
        }
        
        storeListTitleLabel.snp.makeConstraints {
            $0.top.equalToSuperview().offset(12)
            $0.leading.equalToSuperview().offset(12)
            $0.height.equalTo(18)
        }
        
        storeListStackView.snp.makeConstraints {
            $0.leading.trailing.equalToSuperview().inset(12)
            $0.top.equalTo(storeListTitleLabel.snp.bottom).offset(8)
        }
        
        addressLabel.snp.makeConstraints {
            $0.top.equalTo(storeListContainer.snp.bottom).offset(24)
            $0.leading.trailing.equalToSuperview().inset(20)
            $0.height.equalTo(48)
        }
        
        confirmButton.snp.makeConstraints {
            $0.top.equalTo(addressLabel.snp.bottom).offset(24)
            $0.leading.trailing.equalToSuperview().inset(20)
            $0.height.equalTo(48)
        }

        titleLabel.text = Strings.AddressConfirmBottomSheet.titleFormat(viewModel.output.stores.count)
        addressLabel.text = viewModel.output.address
        setupStoreList()
    }
    
    private func setupStoreList() {
        storeListStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let stores = viewModel.output.stores
        let maxRow = 3
        for (index, store) in stores.prefix(min(maxRow, stores.count)).enumerated() {
            let row = StoreRowView(store: store)
            row.addAction(UIAction { [weak self] _ in
                self?.viewModel.input.didTapStore.send(index)
            }, for: .touchUpInside)
            storeListStackView.addArrangedSubview(row)
        }
        
        if stores.count > maxRow {
            let moreLabel = UILabel()
            moreLabel.text = Strings.AddressConfirmBottomSheet.moreFormat(stores.count - maxRow)
            moreLabel.font = Fonts.medium.font(size: 10)
            moreLabel.textColor = Colors.gray50.color
            moreLabel.textAlignment = .left
            moreLabel.snp.makeConstraints {
                $0.height.equalTo(14)
            }
            storeListStackView.addArrangedSubview(moreLabel)
        }
    }
    
    private func bind() {
        closeButton.tapPublisher
            .throttleClick()
            .sink { [weak self] _ in
                self?.dismiss(animated: true)
            }
            .store(in: &cancellables)
        
        confirmButton.tapPublisher
            .throttleClick()
            .subscribe(viewModel.input.didTapConfirm)
            .store(in: &cancellables)
        
        viewModel.output.route
            .main
            .sink(receiveValue: { [weak self] route in
                self?.handleRoute(route)
            })
            .store(in: &cancellables)
    }
}

extension AddressConfirmBottomSheetViewController {
    private func handleRoute(_ route: AddressConfirmBottomSheetViewModel.Route) {
        switch route {
        case .dismiss:
            dismiss(animated: true) { [weak self] in
                self?.onDismissed?()
            }
        case .presentStoreDetail(let storeId):
            presentStoreDetail(storeId: storeId)
        }
    }

    private func presentStoreDetail(storeId: Int) {
        let viewController = Environment.storeInterface.getStoreDetailFullScreenViewController(storeId: storeId)
        let navigationController = UINavigationController(rootViewController: viewController)
        navigationController.isNavigationBarHidden = true
        navigationController.modalPresentationStyle = .fullScreen
        present(navigationController, animated: true)
    }
}

private final class StoreRowView: UIControl {
    enum Layout {
        static let height: CGFloat = 24
        static let space: CGFloat = 4
    }
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.regular.font(size: 14)
        label.textColor = Colors.gray80.color
        label.lineBreakMode = .byTruncatingTail
        label.numberOfLines = 1
        return label
    }()
    
    private let tagStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .horizontal
        stackView.spacing = Layout.space
        stackView.alignment = .trailing
        stackView.setContentHuggingPriority(.required, for: .horizontal)
        return stackView
    }()
    
    private let store: StoreWithExtraResponse
    
    init(store: StoreWithExtraResponse) {
        self.store = store
        super.init(frame: .zero)

        setupUI()
        setupTagStackView()
        accessibilityTraits = .button
        accessibilityLabel = store.store.storeName
    }

    override var isHighlighted: Bool {
        didSet {
            alpha = isHighlighted ? 0.5 : 1
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupUI() {
        titleLabel.text = store.store.storeName
        tagStackView.isUserInteractionEnabled = false
        addSubViews([
            titleLabel,
            tagStackView
        ])
        
        titleLabel.snp.makeConstraints {
            $0.leading.equalToSuperview()
            $0.top.bottom.equalToSuperview()
            $0.trailing.lessThanOrEqualTo(tagStackView.snp.leading).offset(-4)
        }
        
        tagStackView.snp.makeConstraints {
            $0.trailing.equalToSuperview()
            $0.centerY.equalTo(titleLabel)
            $0.width.equalTo(0)
        }
        
        snp.makeConstraints {
            $0.height.equalTo(Layout.height)
        }
    }
    
    private func setupTagStackView() {
        var width: CGFloat = 0
        if store.store.storeType == .bossStore {
            let badge = PaddingLabel(topInset: 3, bottomInset: 3, leftInset: 8, rightInset: 8)
            let text = Strings.AddressConfirmBottomSheet.bossDirectly
            badge.text = text
            badge.font = Fonts.bold.font(size: 12)
            badge.textColor = Colors.mainPink.color
            badge.backgroundColor = Colors.pink100.color
            badge.layer.cornerRadius = 12
            badge.layer.masksToBounds = true
            tagStackView.addArrangedSubview(badge)
            
            width += text.width(font: Fonts.bold.font(size: 12), height: 24) + 17
        }
        
        if let category = store.store.categories.first {
            let tagLabel = PaddingLabel(topInset: 3, bottomInset: 3, leftInset: 8, rightInset: 8)
            let text = "#" + category.name
            tagLabel.text = text
            tagLabel.font = Fonts.medium.font(size: 12)
            tagLabel.textColor = Colors.gray70.color
            tagLabel.backgroundColor = Colors.gray10.color
            tagLabel.layer.cornerRadius = 12
            tagLabel.layer.masksToBounds = true
            tagStackView.addArrangedSubview(tagLabel)
            
            width += text.width(font: Fonts.medium.font(size: 12), height: 24) + 17
        }
        
        let count = max(0, tagStackView.arrangedSubviews.count - 1)
        let space = CGFloat(count) * Layout.space
        width += space
        
        tagStackView.snp.updateConstraints {
            $0.width.equalTo(width)
        }
    }
}

extension AddressConfirmBottomSheetViewController: PanModalPresentable {
    var panScrollable: UIScrollView? { nil }
    
    var shortFormHeight: PanModalHeight { .contentHeight(Layout.calculateHeight(viewModel: viewModel)) }
    
    var longFormHeight: PanModalHeight { shortFormHeight }
    
    var cornerRadius: CGFloat { 24 }
    
    var showDragIndicator: Bool { false }
}
