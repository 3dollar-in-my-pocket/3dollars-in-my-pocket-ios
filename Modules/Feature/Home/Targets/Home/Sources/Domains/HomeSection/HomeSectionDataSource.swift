import UIKit
import Combine

import Common
import Model

final class HomeSectionDataSource: UICollectionViewDiffableDataSource<Int, String> {
    typealias Snapshot = NSDiffableDataSourceSnapshot<Int, String>

    let renderer: HomeSectionCellRenderer
    let willDisplayIndex = PassthroughSubject<Int, Never>()
    private var items: [String: HomeSectionItemViewData] = [:]

    init(collectionView: UICollectionView, adType: AdType, rootViewController: UIViewController) {
        let renderer = HomeSectionCellRenderer(
            collectionView: collectionView,
            adType: adType,
            rootViewController: rootViewController
        )
        self.renderer = renderer

        var itemProvider: ((String) -> HomeSectionItemViewData?)?
        super.init(collectionView: collectionView) { collectionView, indexPath, identifier in
            guard let item = itemProvider?(identifier) else { return UICollectionViewCell() }
            return renderer.cell(collectionView: collectionView, indexPath: indexPath, item: item)
        }
        itemProvider = { [weak self] identifier in
            self?.items[identifier]
        }

        collectionView.delegate = self
    }

    func reload(_ newItems: [HomeSectionItemViewData]) {
        let previousItems = items
        items = Dictionary(newItems.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        let identifiers = newItems.map(\.id)
        var snapshot = Snapshot()
        snapshot.appendSections([0])
        snapshot.appendItems(identifiers, toSection: 0)

        let changedIdentifiers = identifiers.filter { identifier in
            guard let previous = previousItems[identifier] else { return false }
            return previous != items[identifier]
        }
        snapshot.reconfigureItems(changedIdentifiers)
        apply(snapshot, animatingDifferences: false)
    }

    func reloadAdmobCards() {
        var snapshot = snapshot()
        let admobIdentifiers = snapshot.itemIdentifiers.filter {
            if case .admobCard = items[$0] { return true }
            return false
        }
        guard admobIdentifiers.isNotEmpty else { return }
        snapshot.reconfigureItems(admobIdentifiers)
        apply(snapshot, animatingDifferences: false)
    }

    private func item(at indexPath: IndexPath) -> HomeSectionItemViewData? {
        itemIdentifier(for: indexPath).flatMap { items[$0] }
    }
}

extension HomeSectionDataSource: UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let item = item(at: indexPath) else { return }
        renderer.didSelect(item)
    }

    func collectionView(
        _ collectionView: UICollectionView,
        willDisplay cell: UICollectionViewCell,
        forItemAt indexPath: IndexPath
    ) {
        if let item = item(at: indexPath) {
            renderer.willDisplay(item)
        }
        willDisplayIndex.send(indexPath.item)
    }

    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        sizeForItemAt indexPath: IndexPath
    ) -> CGSize {
        guard let item = item(at: indexPath) else { return .zero }
        return renderer.size(for: item, width: collectionView.bounds.width)
    }
}
