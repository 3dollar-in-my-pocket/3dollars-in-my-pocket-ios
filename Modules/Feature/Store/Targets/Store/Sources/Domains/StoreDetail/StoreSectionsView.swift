import UIKit

import Common
import DesignSystem
import Model
import StoreInterface

import SnapKit

final class StoreSectionsView: UIView {
    enum Style {
        case detail
        case preview
    }

    private enum PreviewLayout {
        static let topInset: CGFloat = 16
        static let bottomInset: CGFloat = 4
        static let sectionSpacing: CGFloat = 16
    }

    let style: Style
    let collectionView: UICollectionView
    weak var rootViewController: UIViewController?

    var onAction: ((StoreSectionAction) -> Void)?
    var onTapImageGallery: (([SDImage], Int) -> Void)?
    var onClickAd: ((SDClickLog?) -> Void)?
    var onTapThreadPostLink: ((URL, SDClickLog?) -> Void)?
    var onImpression: ((SDImpressionLog?) -> Void)?
    var onScroll: ((UIScrollView) -> Void)?
    var onEvent: ((StorePreviewSectionsEvent) -> Void)?
    var onContentHeightChanged: ((CGFloat) -> Void)?

    private(set) var isDisplayed: Bool
    var selectedTabIndex = 0

    private(set) var sections: [any StoreSectionComponent] = []
    private var identifiers: [String] = []
    private var sectionsByIdentifier: [String: any StoreSectionComponent] = [:]
    private var failedAdmobIdentifiers = Set<String>()
    private var displayedImpressionIdentifiers = Set<String>()
    private var expandedMenuIdentifiers = Set<String>()
    private var expandedPostCardIds = Set<String>()
    private var threadPostHeights: [[String]: CGFloat] = [:]
    private var isFavorited = false
    private var lastReportedContentHeight: CGFloat?
    private var lastReportedCollapsedHeight: CGFloat?
    private var contentSizeObservation: NSKeyValueObservation?
    private lazy var dataSource = makeDataSource()

    init(style: Style) {
        self.style = style
        self.isDisplayed = style == .preview
        self.collectionView = UICollectionView(frame: .zero, collectionViewLayout: Self.makeLayout(style: style))
        super.init(frame: .zero)
        setup()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func setup() {
        addSubview(collectionView)
        collectionView.snp.makeConstraints { $0.edges.equalToSuperview() }
        collectionView.backgroundColor = .clear
        collectionView.showsVerticalScrollIndicator = false
        collectionView.delegate = self
        collectionView.register([
            StoreCalloutCell.self,
            StoreScreenPreviewCell.self,
            StorePreviewSheetCell.self,
            StoreEditCell.self,
            StoreMarginCell.self,
            StoreRelatedStoresV2Cell.self,
            StoreAdmobCell.self,
            StoreTabCell.self,
            StoreCouponCell.self,
            StoreVisitCell.self,
            StorePostCell.self,
            StoreImageCell.self,
            StoreAppearanceDayCell.self,
            StoreInfoV1Cell.self,
            StoreInfoV2Cell.self,
            StoreCTACell.self,
            StoreReviewCell.self,
            StoreSkeletonCell.self,
            StoreThreadPostCell.self,
            StoreAdCell.self,
            StorePreviewMoreCell.self
        ])

        switch style {
        case .detail:
            collectionView.alwaysBounceVertical = true
        case .preview:
            collectionView.isScrollEnabled = false
            contentSizeObservation = collectionView.observe(\.contentSize, options: [.new]) { [weak self] _, _ in
                self?.reportContentHeightIfNeeded()
            }
        }
    }

    func apply(_ sections: [any StoreSectionComponent]) {
        let sections = style == .preview ? sections : sections.filter { ($0 is StorePreviewMoreSection).isNot }
        let identifiers = sections.enumerated().map { "\($0.offset)-\($0.element.type.rawValue)" }
        let previousSectionsByIdentifier = sectionsByIdentifier
        let previousStoreId = Self.storeId(in: self.sections)
        let currentStoreId = Self.storeId(in: sections)
        self.sections = sections
        self.identifiers = identifiers
        sectionsByIdentifier = Dictionary(uniqueKeysWithValues: zip(identifiers, sections))
        let isReusedForAnotherStore = previousStoreId != currentStoreId
        if isReusedForAnotherStore {
            failedAdmobIdentifiers.removeAll()
        }
        failedAdmobIdentifiers.formIntersection(identifiers)
        displayedImpressionIdentifiers.removeAll()
        expandedMenuIdentifiers.formIntersection(identifiers)
        let postCardIds = sections.compactMap { $0 as? StorePostSection }.flatMap { $0.cards.map(\.cardId) }
        expandedPostCardIds.formIntersection(postCardIds)

        let changedIdentifiers = identifiers.filter { identifier in
            guard let previous = previousSectionsByIdentifier[identifier],
                  let current = sectionsByIdentifier[identifier] else { return false }
            return AnyHashable(previous) != AnyHashable(current)
        }
        applySnapshot(reconfiguring: changedIdentifiers)
    }

    private static func storeId(in sections: [any StoreSectionComponent]) -> String? {
        sections.compactMap { $0 as? StoreScreenPreviewSection }.first?.additionalInfos.storeId
    }

    func setDisplayed() {
        guard isDisplayed.isNot else { return }
        isDisplayed = true
        let displayDependentIdentifiers = dataSource.snapshot().itemIdentifiers.filter {
            sectionsByIdentifier[$0] is StoreAdmobSection || sectionsByIdentifier[$0] is StoreThreadPostEmbedSection
        }
        if displayDependentIdentifiers.isEmpty.isNot {
            var snapshot = dataSource.snapshot()
            snapshot.reconfigureItems(displayDependentIdentifiers)
            dataSource.apply(snapshot, animatingDifferences: false)
        }
        sendVisibleImpressionLogs()
    }

    func itemIndex(where predicate: (any StoreSectionComponent) -> Bool) -> Int? {
        dataSource.snapshot().itemIdentifiers.firstIndex { identifier in
            sectionsByIdentifier[identifier].map(predicate) ?? false
        }
    }

    func sendVisibleImpressionLogs() {
        collectionView.indexPathsForVisibleItems.forEach { sendImpressionLogIfNeeded(at: $0) }
    }

    private func applySnapshot(reconfiguring changedIdentifiers: [String] = []) {
        let visibleIdentifiers = identifiers.filter { failedAdmobIdentifiers.contains($0).isNot }
        let isSectionCompositionChanged = dataSource.snapshot().itemIdentifiers != visibleIdentifiers
        if isSectionCompositionChanged {
            (collectionView.collectionViewLayout as? StickySectionLayout)?.clear()
        }

        var snapshot = NSDiffableDataSourceSnapshot<Int, String>()
        snapshot.appendSections([0])
        snapshot.appendItems(visibleIdentifiers)
        let reconfigured = changedIdentifiers.filter { visibleIdentifiers.contains($0) }
        if reconfigured.isEmpty.isNot {
            snapshot.reconfigureItems(reconfigured)
        }
        dataSource.apply(snapshot, animatingDifferences: false)
        collectionView.layoutIfNeeded()
        sendVisibleImpressionLogs()
    }

    private func reconfigure(identifier: String) {
        var snapshot = dataSource.snapshot()
        guard snapshot.itemIdentifiers.contains(identifier) else { return }
        snapshot.reconfigureItems([identifier])
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    private func hideFailedAdmob(identifier: String) {
        guard style == .preview, failedAdmobIdentifiers.insert(identifier).inserted else { return }
        applySnapshot()
    }

    private func expandMenu(identifier: String) {
        guard expandedMenuIdentifiers.insert(identifier).inserted else { return }
        reconfigure(identifier: identifier)
    }

    private func expandPost(identifier: String, cardId: String) {
        guard expandedPostCardIds.insert(cardId).inserted else { return }
        reconfigure(identifier: identifier)
    }

    private func updateThreadPostHeight(_ height: CGFloat, permalinks: [String]) {
        if let previousHeight = threadPostHeights[permalinks], abs(previousHeight - height) <= 0.5 { return }
        threadPostHeights[permalinks] = height
        let identifier = dataSource.snapshot().itemIdentifiers.first {
            (sectionsByIdentifier[$0] as? StoreThreadPostEmbedSection)?.permalinks == permalinks
        }
        guard let identifier else { return }
        reconfigure(identifier: identifier)
        sendVisibleImpressionLogs()
    }

    private func reportContentHeightIfNeeded() {
        let itemIdentifiers = dataSource.snapshot().itemIdentifiers
        let height = itemIdentifiers.isEmpty
            ? 0
            : previewMorePeekContentHeight(itemIdentifiers: itemIdentifiers) ?? collectionView.contentSize.height
        let collapsedHeight = collapsedContentHeight
        let isSameHeight = lastReportedContentHeight.map { abs($0 - height) <= 0.5 } ?? false
        let isSameCollapsedHeight = Self.isSameHeight(lastReportedCollapsedHeight, collapsedHeight)
        if isSameHeight, isSameCollapsedHeight { return }
        lastReportedContentHeight = height
        lastReportedCollapsedHeight = collapsedHeight
        onContentHeightChanged?(height)
    }

    private static func isSameHeight(_ lhs: CGFloat?, _ rhs: CGFloat?) -> Bool {
        switch (lhs, rhs) {
        case (nil, nil):
            return true
        case let (lhs?, rhs?):
            return abs(lhs - rhs) <= 0.5
        default:
            return false
        }
    }

    private func previewMorePeekContentHeight(itemIdentifiers: [String]) -> CGFloat? {
        guard let lastIdentifier = itemIdentifiers.last,
              sectionsByIdentifier[lastIdentifier] is StorePreviewMoreSection,
              let attributes = collectionView.collectionViewLayout.layoutAttributesForItem(
                at: IndexPath(item: itemIdentifiers.count - 1, section: 0)
              ) else { return nil }
        return attributes.frame.minY + StorePreviewMoreCell.Layout.peekHeight
    }

    private func sendImpressionLogIfNeeded(at indexPath: IndexPath) {
        guard isDisplayed,
              let identifier = dataSource.itemIdentifier(for: indexPath),
              let component = sectionsByIdentifier[identifier],
              isImpressionReady(component),
              displayedImpressionIdentifiers.insert(identifier).inserted else { return }

        onImpression?(component.impressionLog)
        if let section = component as? StoreAdmobSection {
            onImpression?(section.cards.first?.impressionLog)
        }
        if let section = component as? StoreAdSection {
            onImpression?(section.cards.first?.impressionLog)
        }
    }

    private func isImpressionReady(_ component: any StoreSectionComponent) -> Bool {
        guard let section = component as? StoreThreadPostEmbedSection else { return true }
        return (threadPostHeights[section.permalinks] ?? 0) > 0
    }

    private static func makeLayout(style: Style) -> UICollectionViewLayout {
        let item = NSCollectionLayoutItem(layoutSize: NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1),
            heightDimension: .estimated(120)
        ))
        let group = NSCollectionLayoutGroup.vertical(
            layoutSize: NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1),
                heightDimension: .estimated(120)
            ),
            subitems: [item]
        )
        let section = NSCollectionLayoutSection(group: group)

        switch style {
        case .detail:
            section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 24, trailing: 0)
            return StickySectionLayout(section: section)
        case .preview:
            section.interGroupSpacing = PreviewLayout.sectionSpacing
            section.contentInsets = NSDirectionalEdgeInsets(
                top: PreviewLayout.topInset,
                leading: 0,
                bottom: PreviewLayout.bottomInset,
                trailing: 0
            )
            return UICollectionViewCompositionalLayout(section: section)
        }
    }

    private func makeDataSource() -> UICollectionViewDiffableDataSource<Int, String> {
        UICollectionViewDiffableDataSource<Int, String>(collectionView: collectionView) { [weak self] collectionView, indexPath, identifier in
            guard let self,
                  let component = self.sectionsByIdentifier[identifier],
                  let cell = self.makeCell(for: component, identifier: identifier, indexPath: indexPath, in: collectionView) else {
                return nil
            }
            cell.contentView.backgroundColor = component.style.flatMap { UIColor(hex: $0.backgroundColor) } ?? Colors.systemWhite.color
            return cell
        }
    }

    // swiftlint:disable:next cyclomatic_complexity - 서버 섹션 타입별 셀 매핑 테이블이라 한곳에 모아 둔다
    private func makeCell(
        for component: any StoreSectionComponent,
        identifier: String,
        indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        let actionHandler: (StoreSectionAction) -> Void = { [weak self] in
            self?.onAction?($0)
        }
        if let section = component as? StoreThreadPostEmbedSection {
            return makeThreadPostCell(section, indexPath: indexPath, in: collectionView)
        }
        if let section = component as? StoreAdSection {
            return makeAdCell(section, indexPath: indexPath, in: collectionView, actionHandler: actionHandler)
        }

        switch component {
        case let section as StoreCalloutSection:
            let cell: StoreCalloutCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section); cell.onAction = actionHandler; return cell
        case let section as StoreScreenPreviewSection:
            return makePreviewCell(section, indexPath: indexPath, in: collectionView, actionHandler: actionHandler)
        case let section as StoreEditSection:
            let cell: StoreEditCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section); cell.onAction = actionHandler; return cell
        case let section as StoreMarginSection:
            let cell: StoreMarginCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section); return cell
        case let section as StoreRelatedStoresSectionV2:
            let cell: StoreRelatedStoresV2Cell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section); cell.onAction = actionHandler; return cell
        case let section as StoreAdmobSection:
            return makeAdmobCell(section, identifier: identifier, indexPath: indexPath, in: collectionView)
        case let section as StoreTabSection:
            let cell: StoreTabCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section, selectedIndex: selectedTabIndex)
            cell.onSelectTab = { [weak self] in self?.selectedTabIndex = $0 }
            cell.onAction = actionHandler
            return cell
        case let section as StoreCouponSection:
            let cell: StoreCouponCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section); cell.onAction = actionHandler; return cell
        case let section as StoreVisitSection:
            let cell: StoreVisitCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section); cell.onAction = actionHandler; return cell
        case let section as StorePostSection:
            let cell: StorePostCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section, expandedCardIds: expandedPostCardIds)
            cell.onAction = actionHandler
            cell.onToggleBodyExpansion = { [weak self] cardId in
                self?.expandPost(identifier: identifier, cardId: cardId)
            }
            cell.onTapImage = { [weak self] images, index in self?.onTapImageGallery?(images, index) }
            return cell
        case let section as StoreImageSection:
            let cell: StoreImageCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section); cell.onAction = actionHandler; return cell
        case let section as StoreAppearanceDaySection:
            let cell: StoreAppearanceDayCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section); cell.onAction = actionHandler; return cell
        case let section as StoreInfoV1Section:
            let cell: StoreInfoV1Cell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section, isMenuExpanded: expandedMenuIdentifiers.contains(identifier))
            cell.onAction = actionHandler
            cell.onToggleMenuExpansion = { [weak self] in self?.expandMenu(identifier: identifier) }
            return cell
        case let section as StoreInfoV2Section:
            let cell: StoreInfoV2Cell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section, isMenuExpanded: expandedMenuIdentifiers.contains(identifier))
            cell.onAction = actionHandler
            cell.onToggleMenuExpansion = { [weak self] in self?.expandMenu(identifier: identifier) }
            cell.onTapGalleryImage = { [weak self] images, index in self?.onTapImageGallery?(images, index) }
            return cell
        case let section as StoreCTASection:
            let cell: StoreCTACell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section); cell.onAction = actionHandler; return cell
        case let section as StoreReviewSection:
            let cell: StoreReviewCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section)
            cell.onAction = actionHandler
            cell.onTapImage = { [weak self] images, index in self?.onTapImageGallery?(images, index) }
            return cell
        case let section as StorePreviewMoreSection:
            let cell: StorePreviewMoreCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section); return cell
        case is StoreSkeletonSection:
            let cell: StoreSkeletonCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            return cell
        default:
            return nil
        }
    }

    private func makePreviewCell(
        _ section: StoreScreenPreviewSection,
        indexPath: IndexPath,
        in collectionView: UICollectionView,
        actionHandler: @escaping (StoreSectionAction) -> Void
    ) -> UICollectionViewCell {
        switch style {
        case .detail:
            let cell: StoreScreenPreviewCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section)
            cell.onAction = actionHandler
            cell.onTapImage = { [weak self] images, index in self?.onTapImageGallery?(images, index) }
            return cell
        case .preview:
            let cell: StorePreviewSheetCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(section, isFavorited: isFavorited)
            cell.onEvent = { [weak self] in self?.onEvent?($0) }
            return cell
        }
    }

    private func makeAdmobCell(
        _ section: StoreAdmobSection,
        identifier: String,
        indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell {
        let cell: StoreAdmobCell = collectionView.dequeueReusableCell(indexPath: indexPath)
        if let rootViewController {
            cell.bind(section, rootViewController: rootViewController, isDisplayed: isDisplayed)
        }
        cell.onClickAd = { [weak self] in
            self?.onClickAd?(section.cards.first?.clickLog)
        }
        cell.onLoadFailed = { [weak self] in
            self?.hideFailedAdmob(identifier: identifier)
        }
        return cell
    }

    private func makeAdCell(
        _ section: StoreAdSection,
        indexPath: IndexPath,
        in collectionView: UICollectionView,
        actionHandler: @escaping (StoreSectionAction) -> Void
    ) -> UICollectionViewCell {
        let cell: StoreAdCell = collectionView.dequeueReusableCell(indexPath: indexPath)
        cell.bind(section)
        cell.onTap = { [weak self] card in
            if let link = card.link {
                actionHandler(.link(link, clickLog: card.clickLog))
            } else {
                self?.onClickAd?(card.clickLog)
            }
        }
        return cell
    }

    private func makeThreadPostCell(
        _ section: StoreThreadPostEmbedSection,
        indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell {
        let cell: StoreThreadPostCell = collectionView.dequeueReusableCell(indexPath: indexPath)
        let permalinks = section.permalinks
        cell.bind(section, height: threadPostHeights[permalinks], isDisplayed: isDisplayed)
        cell.onHeightSettled = { [weak self] height in
            self?.updateThreadPostHeight(height, permalinks: permalinks)
        }
        cell.onOpenURL = { [weak self] url, clickLog in
            self?.onTapThreadPostLink?(url, clickLog)
        }
        return cell
    }
}

extension StoreSectionsView: StorePreviewSectionsViewProtocol {
    var collapsedContentHeight: CGFloat? {
        guard style == .preview else { return nil }
        let previewSheetCell = collectionView.visibleCells
            .compactMap { $0 as? StorePreviewSheetCell }
            .first
        guard let previewSheetCell else { return nil }
        return previewSheetCell.frame.minY + previewSheetCell.collapsedVisibleHeight
    }

    var isPeekingNextSection: Bool {
        guard let lastIdentifier = dataSource.snapshot().itemIdentifiers.last else { return false }
        return sectionsByIdentifier[lastIdentifier] is StorePreviewMoreSection
    }

    func setFavorited(_ isFavorited: Bool) {
        guard self.isFavorited != isFavorited else { return }
        self.isFavorited = isFavorited
        updateFavoriteButtonInVisibleCellsWithoutReconfiguring(isFavorited)
    }

    private func updateFavoriteButtonInVisibleCellsWithoutReconfiguring(_ isFavorited: Bool) {
        collectionView.visibleCells
            .compactMap { $0 as? StorePreviewSheetCell }
            .forEach { $0.setFavorited(isFavorited) }
    }
}

extension StoreSectionsView: UICollectionViewDelegate {
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        onScroll?(scrollView)
    }

    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        (collectionView.collectionViewLayout as? StickySectionLayout)?.registerIfNeeded(cell: cell, indexPath: indexPath)
        sendImpressionLogIfNeeded(at: indexPath)
        if style == .preview, cell is StorePreviewSheetCell {
            DispatchQueue.main.async { [weak self] in
                self?.reportContentHeightIfNeeded()
            }
        }
    }
}
