import UIKit
import Combine

import Model

struct HomeNewsSection: Hashable {
    enum Kind: Hashable {
        case status
        case items
    }

    let kind: Kind
    var items: [HomeNewsSectionItem]

    static func == (lhs: HomeNewsSection, rhs: HomeNewsSection) -> Bool {
        lhs.kind == rhs.kind
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(kind)
    }
}

enum HomeNewsSectionItem: Hashable {
    case header(SDHeader)
    case skeleton(Int)
    case empty
    case error
    case item(HomeSectionItemViewData)
}

enum HomeNewsItemIdentifier: Hashable {
    case header
    case skeleton(Int)
    case empty
    case error
    case item(String)
}

final class HomeNewsDataSource: UICollectionViewDiffableDataSource<HomeNewsSection.Kind, HomeNewsItemIdentifier> {
    typealias Snapshot = NSDiffableDataSourceSnapshot<HomeNewsSection.Kind, HomeNewsItemIdentifier>

    let renderer: HomeSectionCellRenderer
    let didTapRetry = PassthroughSubject<Void, Never>()
    private var items: [HomeNewsItemIdentifier: HomeNewsSectionItem] = [:]

    init(collectionView: UICollectionView, rootViewController: UIViewController) {
        let renderer = HomeSectionCellRenderer(
            collectionView: collectionView,
            adType: .localNewsFeed,
            admobStyle: .card,
            rootViewController: rootViewController
        )
        self.renderer = renderer
        let didTapRetry = didTapRetry

        var itemProvider: ((HomeNewsItemIdentifier) -> HomeNewsSectionItem?)?
        super.init(collectionView: collectionView) { collectionView, indexPath, identifier in
            switch itemProvider?(identifier) {
            case .header(let header):
                let cell: HomeNewsHeaderCell = collectionView.dequeueReusableCell(indexPath: indexPath)
                cell.bind(header: header)
                return cell
            case .skeleton:
                let cell: HomeNewsSkeletonCell = collectionView.dequeueReusableCell(indexPath: indexPath)
                return cell
            case .empty:
                let cell: HomeNewsEmptyCell = collectionView.dequeueReusableCell(indexPath: indexPath)
                return cell
            case .error:
                let cell: HomeNewsErrorCell = collectionView.dequeueReusableCell(indexPath: indexPath)
                cell.onTapRetry = { didTapRetry.send(()) }
                return cell
            case .item(let item):
                return renderer.cell(collectionView: collectionView, indexPath: indexPath, item: item)
            case .none:
                return UICollectionViewCell()
            }
        }
        itemProvider = { [weak self] identifier in
            self?.items[identifier]
        }

        collectionView.register([
            HomeNewsHeaderCell.self,
            HomeNewsSkeletonCell.self,
            HomeNewsEmptyCell.self,
            HomeNewsErrorCell.self
        ])
    }

    func reload(_ sections: [HomeNewsSection]) {
        let previousItems = items
        var newItems: [HomeNewsItemIdentifier: HomeNewsSectionItem] = [:]
        var snapshot = Snapshot()

        for section in sections {
            let identifiers = section.items.map(Self.identifier)
            snapshot.appendSections([section.kind])
            snapshot.appendItems(identifiers, toSection: section.kind)
            for (identifier, item) in zip(identifiers, section.items) {
                newItems[identifier] = item
            }
        }
        items = newItems

        let changedIdentifiers = snapshot.itemIdentifiers.filter { identifier in
            guard let previous = previousItems[identifier] else { return false }
            return previous != newItems[identifier]
        }
        snapshot.reconfigureItems(changedIdentifiers)
        apply(snapshot, animatingDifferences: false)
    }

    func item(at indexPath: IndexPath) -> HomeNewsSectionItem? {
        itemIdentifier(for: indexPath).flatMap { items[$0] }
    }

    private static func identifier(_ item: HomeNewsSectionItem) -> HomeNewsItemIdentifier {
        switch item {
        case .header:
            return .header
        case .skeleton(let index):
            return .skeleton(index)
        case .empty:
            return .empty
        case .error:
            return .error
        case .item(let item):
            return .item(item.id)
        }
    }
}
