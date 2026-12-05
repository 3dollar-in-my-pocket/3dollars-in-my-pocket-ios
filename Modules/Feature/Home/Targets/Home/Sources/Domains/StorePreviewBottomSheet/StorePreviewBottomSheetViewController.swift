import UIKit
import Combine

import Common
import DesignSystem
import Log
import Model
import StoreInterface

import SnapKit

final class StorePreviewBottomSheetViewController: BaseViewController {
    private enum Layout {
        static let grabberAreaHeight: CGFloat = HandleBar.Layout.handleTopInset + HandleBar.Layout.handleSize.height
        static let contentTop: CGFloat = grabberAreaHeight + 16
        static let horizontalMargin: CGFloat = 20
        static let detailNavigationBarHeight: CGFloat = 56
        static let detailTitleFullyVisibleScrollOffset: CGFloat = 48
        static let edgeSwipeCloseTranslation: CGFloat = 80
        static let edgeSwipeCloseVelocity: CGFloat = 500
        static let edgeSwipeStartWidth: CGFloat = 24
    }

    private lazy var sectionsView = Environment.storeInterface.createStorePreviewSectionsView(rootViewController: self)

    private let loadingOnlyTopButtonStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 4
        return stack
    }()

    private let saveButton = StorePreviewBottomSheetViewController.makeIconButton(
        icon: Icons.bookmarkLine.image
    )

    private let closeButton = StorePreviewBottomSheetViewController.makeIconButton(
        icon: Icons.close.image
    )

    private let detailContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = Colors.systemWhite.color
        view.isHidden = true
        return view
    }()

    private let fullStateOnlyNavigationBar = UIView()

    private let belowChipsCoverWhenCollapsed: UIView = {
        let view = UIView()
        view.backgroundColor = Colors.systemWhite.color
        view.alpha = 0
        view.isUserInteractionEnabled = false
        return view
    }()

    private var belowChipsCoverTopConstraint: Constraint?

    private let detailNavigationTitleLabel: UILabel = {
        let label = UILabel()
        label.font = Fonts.semiBold.font(size: 16)
        label.textColor = Colors.gray100.color
        label.textAlignment = .center
        label.alpha = 0
        label.lineBreakMode = .byTruncatingTail
        return label
    }()

    private let collapseButton = StorePreviewBottomSheetViewController.makeDetailNavigationButton(
        icon: Icons.chevronLeft.image
    )

    private let detailSaveButton = StorePreviewBottomSheetViewController.makeDetailNavigationButton(
        icon: Icons.bookmarkLine.image
    )

    private let detailCloseButton = StorePreviewBottomSheetViewController.makeDetailNavigationButton(
        icon: Icons.close.image
    )

    private var viewModel: StorePreviewBottomSheetViewModel
    private var detailViewController: UIViewController?
    private var previewSection: StoreScreenPreviewSection?
    private var isTrackingDetailScroll = false
    private var isPanelAtFull = false
    private var displayItemModalViews: [UIView] = []
    private let skeletonView = StorePreviewSkeletonView()
    private var isLoadingPreview = true
    private var isCollapsed = false
    private lazy var edgeSwipeCloseGesture: UIPanGestureRecognizer = {
        let gesture = UIPanGestureRecognizer(target: self, action: #selector(didEdgeSwipe(_:)))
        gesture.delegate = self
        return gesture
    }()

    var onRequestExpandPanel: (() -> Void)?
    var onRequestCollapsePanel: (() -> Void)?
    var onRequestRestoreFromCollapsed: (() -> Void)?
    var onRequestTrackDetailScroll: ((UIScrollView) -> Void)?
    var onRequestPresentVisit: ((Int) -> Void)?
    var onRequestPresentReviewWrite: ((Int, String?) -> Void)?
    var onRequestShare: ((_ storeId: Int, _ storeName: String, _ latitude: Double, _ longitude: Double) -> Void)?
    var onRequestPresentNavigation: ((Double, Double, String) -> Void)?
    var onRequestOpenLink: ((SDLink) -> Void)?
    var onRequestAddPhoto: ((Int) -> Void)?
    var onRequestClose: (() -> Void)?
    var onMarkersLoaded: (([HomeListCardMarker]) -> Void)?
    var onContentHeightChanged: ((_ height: CGFloat, _ isPeekingNextSection: Bool, _ collapsedHeight: CGFloat?) -> Void)?

    init(viewModel: StorePreviewBottomSheetViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupViews()
        bindConstraints()
        setupActions()
        bindSectionsViewToCurrentViewModel()
        bind()
        updateLoadingState()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel.input.load.send(())
        loadDetail()
    }

    func reload() {
        viewModel.input.load.send(())
        loadDetail()
    }

    private func loadDetail() {
        if detailViewController == nil {
            embedStoreSectionsIfNeeded()
        } else {
            (detailViewController as? StoreDetailSectionsLoadable)?.reloadSections()
        }
    }

    func update(viewModel: StorePreviewBottomSheetViewModel) {
        cancellables.removeAll()
        self.viewModel = viewModel
        let wasShowingDetail = isPanelAtFull
        dismissDisplayItemModals()
        resetDetail()
        setSaveButton(isFavorited: false)
        bind()
        let isOnScreenWithoutViewWillAppear = viewIfLoaded?.window != nil
        if isOnScreenWithoutViewWillAppear {
            viewModel.input.load.send(())
            loadDetail()
        }
        if wasShowingDetail {
            didReachFullState()
        }
    }

    func clearContent() {
        previewSection = nil
        sectionsView.apply([])
        setSaveButton(isFavorited: false)
        isLoadingPreview = true
        updateLoadingState()
    }

    private func updateLoadingState() {
        let isShowingDetail = detailContainerView.isHidden.isNot
        skeletonView.isHidden = isLoadingPreview.isNot || isShowingDetail
        loadingOnlyTopButtonStack.isHidden = isLoadingPreview.isNot || isShowingDetail
        sectionsView.isHidden = isLoadingPreview || isShowingDetail
    }

    private func resetDetail() {
        if let detailViewController {
            detailViewController.willMove(toParent: nil)
            detailViewController.view.removeFromSuperview()
            detailViewController.removeFromParent()
            self.detailViewController = nil
        }
        previewSection = nil
        isTrackingDetailScroll = false
        detailNavigationTitleLabel.text = nil
        detailNavigationTitleLabel.alpha = 0
        detailContainerView.isHidden = true
        fullStateOnlyNavigationBar.alpha = 0
        updateLoadingState()
    }

    private func setupViews() {
        view.backgroundColor = Colors.systemWhite.color

        [
            sectionsView,
            belowChipsCoverWhenCollapsed,
            skeletonView,
            loadingOnlyTopButtonStack,
            detailContainerView,
            fullStateOnlyNavigationBar
        ].forEach { view.addSubview($0) }
        belowChipsCoverWhenCollapsed.addGestureRecognizer(
            UITapGestureRecognizer(target: self, action: #selector(didTapBelowChipsCover))
        )

        view.addGestureRecognizer(edgeSwipeCloseGesture)

        loadingOnlyTopButtonStack.addArrangedSubview(saveButton)
        loadingOnlyTopButtonStack.addArrangedSubview(closeButton)

        fullStateOnlyNavigationBar.backgroundColor = Colors.systemWhite.color
        fullStateOnlyNavigationBar.alpha = 0
        [collapseButton, detailNavigationTitleLabel, detailSaveButton, detailCloseButton].forEach {
            fullStateOnlyNavigationBar.addSubview($0)
        }
    }

    private func bindConstraints() {
        saveButton.snp.makeConstraints { $0.size.equalTo(32) }
        closeButton.snp.makeConstraints { $0.size.equalTo(32) }

        loadingOnlyTopButtonStack.snp.makeConstraints {
            $0.top.equalToSuperview().offset(Layout.contentTop)
            $0.trailing.equalToSuperview().offset(-Layout.horizontalMargin)
            $0.height.equalTo(32)
        }

        skeletonView.snp.makeConstraints {
            $0.top.equalToSuperview().offset(Layout.contentTop)
            $0.leading.equalToSuperview().offset(Layout.horizontalMargin)
            $0.trailing.equalTo(loadingOnlyTopButtonStack.snp.leading).offset(-8)
            $0.height.equalTo(StorePreviewSkeletonView.Layout.height)
        }

        sectionsView.snp.makeConstraints {
            $0.top.equalToSuperview().offset(Layout.grabberAreaHeight)
            $0.leading.trailing.bottom.equalToSuperview()
        }

        belowChipsCoverWhenCollapsed.snp.makeConstraints {
            belowChipsCoverTopConstraint = $0.top.equalToSuperview().constraint
            $0.leading.trailing.bottom.equalToSuperview()
        }

        detailContainerView.snp.makeConstraints {
            $0.top.equalTo(fullStateOnlyNavigationBar.snp.bottom)
            $0.leading.trailing.bottom.equalToSuperview()
        }

        fullStateOnlyNavigationBar.snp.makeConstraints {
            $0.top.leading.trailing.equalTo(view.safeAreaLayoutGuide)
            $0.height.equalTo(Layout.detailNavigationBarHeight)
        }

        collapseButton.snp.makeConstraints {
            $0.leading.equalToSuperview().offset(12)
            $0.centerY.equalToSuperview()
            $0.size.equalTo(32)
        }

        detailSaveButton.snp.makeConstraints {
            $0.trailing.equalTo(detailCloseButton.snp.leading).offset(-4)
            $0.centerY.equalToSuperview()
            $0.size.equalTo(32)
        }

        detailCloseButton.snp.makeConstraints {
            $0.trailing.equalToSuperview().offset(-20)
            $0.centerY.equalTo(fullStateOnlyNavigationBar)
            $0.size.equalTo(32)
        }

        detailNavigationTitleLabel.snp.makeConstraints {
            $0.leading.equalTo(collapseButton.snp.trailing).offset(12)
            $0.trailing.equalTo(detailSaveButton.snp.leading).offset(-12)
            $0.centerY.equalToSuperview()
        }
    }

    private func bindSectionsViewToCurrentViewModel() {
        sectionsView.onEvent = { [weak self] event in
            guard let self else { return }
            if self.isCollapsed, Self.restoresFromCollapsed(event) {
                self.onRequestRestoreFromCollapsed?()
                return
            }
            switch event {
            case .tapActionBar(let index):
                self.viewModel.input.didTapActionBar.send(index)
            case .tapImage(let index):
                self.viewModel.input.didTapImage.send(index)
            case .tapAddPhoto:
                self.viewModel.input.didTapAddPhoto.send(())
            case .tapBody:
                self.viewModel.input.didTapBody.send(())
            case .tapSave:
                self.viewModel.input.didTapSave.send(())
            case .tapClose:
                self.viewModel.input.didTapClose.send(())
            case .clickAd(let clickLog):
                self.viewModel.input.didClickAd.send(clickLog)
            case .impression(let impressionLog):
                self.viewModel.input.didImpression.send(impressionLog)
            }
        }
        sectionsView.onContentHeightChanged = { [weak self] height in
            guard let self, height > 0 else { return }
            let collapsedHeight = self.sectionsView.collapsedContentHeight.map { Layout.grabberAreaHeight + $0 }
            if let collapsedHeight {
                self.belowChipsCoverTopConstraint?.update(offset: collapsedHeight)
            }
            self.onContentHeightChanged?(
                Layout.grabberAreaHeight + height,
                self.sectionsView.isPeekingNextSection,
                collapsedHeight
            )
        }
    }

    private func bind() {
        viewModel.output.sections
            .receive(on: DispatchQueue.main)
            .sink { [weak self] sections in
                self?.render(sections: sections)
            }
            .store(in: &cancellables)

        viewModel.output.previewSection
            .receive(on: DispatchQueue.main)
            .sink { [weak self] section in
                guard let self else { return }
                self.previewSection = section
                (self.detailViewController as? StoreDetailSectionsLoadable)?.updatePlaceholderPreview(section.placeholder)
            }
            .store(in: &cancellables)

        viewModel.output.markers
            .receive(on: DispatchQueue.main)
            .sink { [weak self] markers in
                self?.onMarkersLoaded?(markers)
            }
            .store(in: &cancellables)

        viewModel.output.isFavoriteOverride
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isFavorited in
                self?.setSaveButton(isFavorited: isFavorited)
            }
            .store(in: &cancellables)

        viewModel.output.detailTitle
            .receive(on: DispatchQueue.main)
            .sink { [weak self] title in
                self?.detailNavigationTitleLabel.text = title
            }
            .store(in: &cancellables)

        viewModel.output.pageViewLog
            .receive(on: DispatchQueue.main)
            .sink { log in
                let parameters: [String: Any] = log.extraParameters
                Environment.appModuleInterface.sendPageView(
                    screenName: log.screenName,
                    type: StorePreviewBottomSheetViewController.self,
                    parameters: parameters
                )
            }
            .store(in: &cancellables)

        viewModel.output.toast
            .receive(on: DispatchQueue.main)
            .sink { message in
                ToastManager.shared.show(message: message)
            }
            .store(in: &cancellables)

        viewModel.output.route
            .receive(on: DispatchQueue.main)
            .sink { [weak self] route in
                guard let self else { return }
                switch route {
                case .expandPanel:
                    self.beginExpandingToFull()
                    self.onRequestExpandPanel?()
                case .presentVisit(let storeId):
                    self.onRequestPresentVisit?(storeId)
                case .presentReviewWrite(let storeId, let storeName):
                    self.onRequestPresentReviewWrite?(storeId, storeName)
                case .share(let storeId, let storeName, let lat, let lng):
                    self.onRequestShare?(storeId, storeName, lat, lng)
                case .presentShareSheet(let url):
                    let activityViewController = UIActivityViewController(
                activityItems: [url],
                applicationActivities: nil
            )
                    activityViewController.popoverPresentationController?.sourceView = self.view
                    self.present(activityViewController, animated: true)
                case .presentNavigation(let lat, let lng, let name):
                    self.onRequestPresentNavigation?(lat, lng, name)
                case .openLink(let link):
                    self.onRequestOpenLink?(link)
                case .presentUploadPhoto(let storeId):
                    self.onRequestAddPhoto?(storeId)
                case .presentPhotoViewer(let imageUrls, let selectedIndex):
                    let viewController = Environment.storeInterface.getPhotoViewerViewController(
                        imageUrls: imageUrls,
                        selectedIndex: selectedIndex
                    )
                    self.present(viewController, animated: true)
                case .presentDisplayItemModal(let itemType, let trigger):
                    let modalView = Environment.storeInterface.presentStoreDisplayItemModal(
                        from: self,
                        storeId: self.viewModel.storeId,
                        itemType: itemType,
                        trigger: trigger,
                        onDisplayed: { [weak self] in
                            self?.viewModel.recordDisplayItemImpression(itemType: itemType)
                        }
                    )
                    if let modalView {
                        self.displayItemModalViews.append(modalView)
                    }
                case .close:
                    self.onRequestClose?()
                }
            }
            .store(in: &cancellables)
    }

    private func setupActions() {
        saveButton.addTarget(self, action: #selector(didTapSaveButton), for: .touchUpInside)
        closeButton.addTarget(self, action: #selector(didTapCloseButton), for: .touchUpInside)
        detailCloseButton.addTarget(self, action: #selector(didTapCloseButton), for: .touchUpInside)
        collapseButton.addTarget(self, action: #selector(didTapCollapseButton), for: .touchUpInside)
        detailSaveButton.addTarget(self, action: #selector(didTapSaveButton), for: .touchUpInside)
    }

    @objc private func didTapSaveButton() {
        viewModel.input.didTapSave.send(())
    }

    @objc private func didTapCloseButton() {
        viewModel.input.didTapClose.send(())
    }

    @objc private func didTapCollapseButton() {
        onRequestCollapsePanel?()
    }

    func beginExpandingToFull() {
        guard detailContainerView.isHidden else { return }
        embedStoreSectionsIfNeeded()
        detailContainerView.isHidden = false
        updateLoadingState()
        showDetailNavigationBar()
        (detailViewController as? StoreDetailSectionsLoadable)?.markSectionsDisplayed()
    }

    func didReachFullState() {
        isCollapsed = false
        setBelowChipsCoverVisible(false)
        isPanelAtFull = true
        beginExpandingToFull()
        trackDetailScrollIfNeeded()
        viewModel.input.didEnterDetail.send(())
    }

    func dismissDisplayItemModals() {
        displayItemModalViews.forEach { $0.removeFromSuperview() }
        displayItemModalViews.removeAll()
    }

    func didReachCollapsedState() {
        didReachTipState()
        isCollapsed = true
        setBelowChipsCoverVisible(true)
    }

    func didReachTipState() {
        isCollapsed = false
        setBelowChipsCoverVisible(false)
        isPanelAtFull = false
        detailContainerView.isHidden = true
        fullStateOnlyNavigationBar.alpha = 0
        updateLoadingState()
    }

    private func showDetailNavigationBar() {
        guard fullStateOnlyNavigationBar.alpha < 1 else { return }
        UIView.animate(withDuration: 0.2) { [weak self] in
            self?.fullStateOnlyNavigationBar.alpha = 1
        }
    }

    private func trackDetailScrollIfNeeded() {
        guard isTrackingDetailScroll.isNot,
              let scrollView = (detailViewController as? StoreDetailSectionsLoadable)?.sectionsScrollView else { return }
        isTrackingDetailScroll = true
        onRequestTrackDetailScroll?(scrollView)
    }

    private func updateDetailNavigationTitle(for contentOffset: CGFloat) {
        detailNavigationTitleLabel.alpha = min(max(contentOffset / Layout.detailTitleFullyVisibleScrollOffset, 0), 1)
    }

    private func embedStoreSectionsIfNeeded() {
        guard detailViewController == nil else { return }
        let storeId = viewModel.storeId
        let detailViewController = Environment.storeInterface.getStoreDetailSectionsViewController(
            storeId: storeId,
            latitude: viewModel.deviceLatitude,
            longitude: viewModel.deviceLongitude,
            placeholderPreview: previewSection?.placeholder,
            onScrollOffsetChanged: { [weak self] contentOffset in
                self?.updateDetailNavigationTitle(for: contentOffset)
            },
            onSectionsLoaded: { }
        )
        addChild(detailViewController)
        detailContainerView.addSubview(detailViewController.view)
        detailViewController.view.snp.makeConstraints { $0.edges.equalToSuperview() }
        detailViewController.didMove(toParent: self)
        self.detailViewController = detailViewController
        (detailViewController as? StoreDetailSectionsLoadable)?.onRequestClose = { [weak self] in
            self?.viewModel.input.didTapClose.send(())
        }
        (detailViewController as? StoreDetailSectionsLoadable)?.loadSectionsIfNeeded()
    }

    private func render(sections: [any StoreSectionComponent]) {
        isLoadingPreview = false
        updateLoadingState()
        sectionsView.apply(sections)
    }

    private static func restoresFromCollapsed(_ event: StorePreviewSectionsEvent) -> Bool {
        switch event {
        case .tapActionBar, .tapImage, .tapAddPhoto, .tapBody:
            return true
        case .tapSave, .tapClose, .clickAd, .impression:
            return false
        }
    }

    private func setBelowChipsCoverVisible(_ isVisible: Bool) {
        belowChipsCoverWhenCollapsed.isUserInteractionEnabled = isVisible
        guard belowChipsCoverWhenCollapsed.alpha != (isVisible ? 1 : 0) else { return }
        UIView.animate(withDuration: 0.2) { [weak self] in
            self?.belowChipsCoverWhenCollapsed.alpha = isVisible ? 1 : 0
        }
    }

    @objc private func didTapBelowChipsCover() {
        onRequestRestoreFromCollapsed?()
    }

    @objc private func didEdgeSwipe(_ gesture: UIPanGestureRecognizer) {
        guard gesture.state == .ended, isPanelAtFull.isNot else { return }
        let translation = gesture.translation(in: view).x
        let velocity = gesture.velocity(in: view).x
        guard translation > Layout.edgeSwipeCloseTranslation || velocity > Layout.edgeSwipeCloseVelocity else { return }
        viewModel.input.didTapClose.send(())
    }

    private static func makeIconButton(icon: UIImage) -> UIButton {
        let button = UIButton()
        button.backgroundColor = Colors.gray10.color
        button.layer.cornerRadius = 16
        button.clipsToBounds = true
        button.contentHorizontalAlignment = .center
        button.contentVerticalAlignment = .center
        button.setImage(
            icon.resizeImage(scaledTo: 20).withTintColor(Colors.gray100.color),
            for: .normal
        )
        return button
    }

    private static func makeDetailNavigationButton(icon: UIImage) -> UIButton {
        let button = UIButton()
        button.setImage(
            icon.resizeImage(scaledTo: 20).withTintColor(Colors.gray100.color),
            for: .normal
        )
        return button
    }

    private func setSaveButton(isFavorited: Bool) {
        let icon = isFavorited ? Icons.bookmarkSolid.image : Icons.bookmarkLine.image
        let color = isFavorited ? Colors.mainRed.color : Colors.gray100.color
        let image = icon.resizeImage(scaledTo: 20).withTintColor(color)
        saveButton.setImage(image, for: .normal)
        detailSaveButton.setImage(image, for: .normal)
        sectionsView.setFavorited(isFavorited)
    }
}

extension StorePreviewBottomSheetViewController: UIGestureRecognizerDelegate {
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer === edgeSwipeCloseGesture else { return true }
        return isPanelAtFull.isNot && isRightwardSwipeFromLeftEdge(edgeSwipeCloseGesture)
    }

    private func isRightwardSwipeFromLeftEdge(_ gesture: UIPanGestureRecognizer) -> Bool {
        let translation = gesture.translation(in: view)
        let startX = gesture.location(in: view).x - translation.x
        let velocity = gesture.velocity(in: view)
        let isHorizontal = abs(velocity.x) > abs(velocity.y)
        return startX <= Layout.edgeSwipeStartWidth && isHorizontal && velocity.x > 0
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        guard gestureRecognizer === edgeSwipeCloseGesture else { return false }
        return otherGestureRecognizer is UIPanGestureRecognizer
            && otherGestureRecognizer !== edgeSwipeCloseGesture
            && (otherGestureRecognizer is UIScreenEdgePanGestureRecognizer).isNot
    }
}
