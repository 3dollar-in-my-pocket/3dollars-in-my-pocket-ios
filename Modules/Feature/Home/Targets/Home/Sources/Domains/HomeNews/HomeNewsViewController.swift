import UIKit
import Combine

import Common
import DesignSystem
import Model
import Log

final class HomeNewsViewController: BaseViewController {
    enum Layout {
        static let statusSectionInset = UIEdgeInsets(top: 16, left: 20, bottom: 16, right: 20)
        static let itemSectionInset = UIEdgeInsets(top: 0, left: 0, bottom: 8, right: 0)
        static let statusItemSpacing: CGFloat = 16
    }

    override var screenName: ScreenName {
        viewModel.output.screenName
    }

    var scrollView: UIScrollView {
        collectionView
    }

    private lazy var collectionView: UICollectionView = {
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: createLayout())
        collectionView.backgroundColor = .clear
        collectionView.showsVerticalScrollIndicator = false
        collectionView.alwaysBounceVertical = true
        return collectionView
    }()

    private let viewModel: HomeNewsViewModel
    private lazy var datasource = HomeNewsDataSource(collectionView: collectionView, rootViewController: self)

    init(viewModel: HomeNewsViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @MainActor required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        setup()
        setupCollectionView()
        bind()
    }

    override func sendPageView() { }

    func load(newsTabId: String, mapLatitude: Double, mapLongitude: Double, maxDistanceM: Double?) {
        viewModel.input.load.send(.init(
            newsTabId: newsTabId,
            latitude: mapLatitude,
            longitude: mapLongitude,
            maxDistanceM: maxDistanceM
        ))
    }

    func scrollToTop() {
        collectionView.setContentOffset(
            CGPoint(x: collectionView.contentOffset.x, y: -collectionView.adjustedContentInset.top),
            animated: false
        )
    }

    private func setup() {
        view.backgroundColor = .clear
        view.addSubview(collectionView)

        collectionView.snp.makeConstraints {
            $0.edges.equalToSuperview()
        }
    }

    private func setupCollectionView() {
        collectionView.dataSource = datasource
        collectionView.delegate = self
    }

    private func bind() {
        datasource.didTapRetry
            .subscribe(viewModel.input.retry)
            .store(in: &cancellables)

        datasource.renderer.action
            .subscribe(viewModel.sectionViewModel.input.action)
            .store(in: &cancellables)

        viewModel.output.datasource
            .main
            .withUnretained(self)
            .sink { (owner: HomeNewsViewController, sections: [HomeNewsSection]) in
                owner.datasource.reload(sections)
            }
            .store(in: &cancellables)

        viewModel.output.scrollToTop
            .main
            .withUnretained(self)
            .sink { (owner: HomeNewsViewController, _) in
                owner.scrollToTop()
            }
            .store(in: &cancellables)
    }

    private func createLayout() -> UICollectionViewLayout {
        let layout = WidthAdaptiveFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumLineSpacing = 0
        return layout
    }

    private func sectionKind(_ section: Int) -> HomeNewsSection.Kind? {
        datasource.snapshot().sectionIdentifiers[safe: section]
    }
}

extension HomeNewsViewController: UICollectionViewDelegateFlowLayout {
    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        insetForSectionAt section: Int
    ) -> UIEdgeInsets {
        switch sectionKind(section) {
        case .status:
            return Layout.statusSectionInset
        case .items:
            var inset = Layout.itemSectionInset
            if section == 0 {
                inset.top = Layout.statusSectionInset.top
            }
            return inset
        case .none:
            return .zero
        }
    }

    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        minimumLineSpacingForSectionAt section: Int
    ) -> CGFloat {
        sectionKind(section) == .status ? Layout.statusItemSpacing : 0
    }

    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        sizeForItemAt indexPath: IndexPath
    ) -> CGSize {
        let statusWidth = collectionView.bounds.width - Layout.statusSectionInset.left - Layout.statusSectionInset.right

        switch datasource.item(at: indexPath) {
        case .header(let header):
            return CGSize(width: statusWidth, height: HomeNewsHeaderCell.Layout.height(header: header))
        case .skeleton:
            return CGSize(width: statusWidth, height: HomeNewsSkeletonCell.Layout.height)
        case .empty:
            return CGSize(width: statusWidth, height: HomeNewsEmptyCell.Layout.height)
        case .error:
            return CGSize(width: statusWidth, height: HomeNewsErrorCell.Layout.height)
        case .item(let item):
            return datasource.renderer.size(for: item, width: collectionView.bounds.width)
        case .none:
            return .zero
        }
    }

    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        guard case .item(let item) = datasource.item(at: indexPath) else { return }
        datasource.renderer.willDisplay(item)
        viewModel.input.willDisplayCell.send(indexPath.item)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard case .item(let item) = datasource.item(at: indexPath) else { return }
        datasource.renderer.didSelect(item)
    }
}
