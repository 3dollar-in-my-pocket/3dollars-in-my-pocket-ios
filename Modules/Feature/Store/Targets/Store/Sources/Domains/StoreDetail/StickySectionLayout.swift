import UIKit

import Common

protocol StickyCell where Self: UICollectionViewCell { }

final class StickySectionLayout: UICollectionViewCompositionalLayout {
    private var stickyIndexPaths: Set<IndexPath> = []

    func registerIfNeeded(cell: UICollectionViewCell, indexPath: IndexPath) {
        guard cell is StickyCell else { return }
        stickyIndexPaths.insert(indexPath)
    }

    func clear() {
        stickyIndexPaths.removeAll()
    }

    override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        guard let collectionView, stickyIndexPaths.isEmpty.isNot else {
            return super.layoutAttributesForElements(in: rect)
        }

        var attributes = super.layoutAttributesForElements(in: rect)?
            .compactMap { $0.copy() as? UICollectionViewLayoutAttributes } ?? []
        let pinnedY = collectionView.contentOffset.y + collectionView.adjustedContentInset.top

        for indexPath in stickyIndexPaths {
            guard indexPath.section < collectionView.numberOfSections,
                  indexPath.item < collectionView.numberOfItems(inSection: indexPath.section) else { continue }

            if let index = attributes.firstIndex(where: {
                $0.indexPath == indexPath && $0.representedElementCategory == .cell
            }) {
                pinIfNeeded(attributes[index], to: pinnedY)
            } else if let stickyAttributes = super.layoutAttributesForItem(at: indexPath)?.copy() as? UICollectionViewLayoutAttributes,
                      stickyAttributes.frame.minY < pinnedY {
                pinIfNeeded(stickyAttributes, to: pinnedY)
                attributes.append(stickyAttributes)
            }
        }
        return attributes
    }

    override func layoutAttributesForItem(at indexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        guard let attributes = super.layoutAttributesForItem(at: indexPath)?.copy() as? UICollectionViewLayoutAttributes else {
            return nil
        }

        if let collectionView, stickyIndexPaths.contains(indexPath) {
            let pinnedY = collectionView.contentOffset.y + collectionView.adjustedContentInset.top
            pinIfNeeded(attributes, to: pinnedY)
        }
        return attributes
    }

    override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool {
        if stickyIndexPaths.isEmpty.isNot {
            return true
        }
        return super.shouldInvalidateLayout(forBoundsChange: newBounds)
    }

    override func invalidationContext(forBoundsChange newBounds: CGRect) -> UICollectionViewLayoutInvalidationContext {
        let context = super.invalidationContext(forBoundsChange: newBounds)
        guard let collectionView,
              collectionView.bounds.size == newBounds.size,
              stickyIndexPaths.isEmpty.isNot else { return context }

        context.invalidateItems(at: Array(stickyIndexPaths))
        return context
    }

    private func pinIfNeeded(_ attributes: UICollectionViewLayoutAttributes, to pinnedY: CGFloat) {
        guard attributes.frame.minY < pinnedY else { return }
        attributes.frame.origin.y = pinnedY
        attributes.zIndex = 1000
    }
}
