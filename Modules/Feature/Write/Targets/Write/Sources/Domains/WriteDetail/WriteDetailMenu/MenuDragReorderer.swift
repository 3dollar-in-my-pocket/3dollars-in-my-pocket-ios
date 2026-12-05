import UIKit

final class MenuDragReorderer: NSObject {
    private enum Layout {
        static let minimumPressDuration: TimeInterval = 0.1
        static let liftedAlpha: CGFloat = 0.9
        static let liftedScale: CGFloat = 1.02
        static let autoScrollEdgeInset: CGFloat = 80
        static let autoScrollStep: CGFloat = 12
        static let animationDuration: TimeInterval = 0.2
    }

    var onMove: ((MenuMove) -> Void)?

    private weak var stackView: UIStackView?
    private weak var draggingRow: UIView?
    private var liftedSnapshot: UIView?
    private var startIndex = 0
    private var touchOffsetY: CGFloat = 0
    private var scrollViewWasScrollEnabled = true

    init(stackView: UIStackView) {
        self.stackView = stackView
        super.init()
    }

    func makeDraggable(handle: UIView) {
        let gesture = UILongPressGestureRecognizer(target: self, action: #selector(didLongPress(_:)))
        gesture.minimumPressDuration = Layout.minimumPressDuration
        handle.isUserInteractionEnabled = true
        handle.addGestureRecognizer(gesture)
    }

    @objc private func didLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard let stackView else { return }

        switch gesture.state {
        case .began:
            beginDragging(handle: gesture.view, location: gesture.location(in: stackView))
        case .changed:
            moveDragging(to: gesture.location(in: stackView))
        case .ended, .cancelled, .failed:
            endDragging()
        default:
            break
        }
    }

    private func beginDragging(handle: UIView?, location: CGPoint) {
        guard let stackView,
              let handle,
              let row = stackView.arrangedSubviews.first(where: { handle.isDescendant(of: $0) }),
              let index = stackView.arrangedSubviews.firstIndex(of: row),
              let snapshot = row.snapshotView(afterScreenUpdates: true) else { return }

        stackView.window?.endEditing(true)
        snapshot.frame = row.frame
        snapshot.alpha = Layout.liftedAlpha
        stackView.addSubview(snapshot)
        UIView.animate(withDuration: Layout.animationDuration) {
            snapshot.transform = CGAffineTransform(scaleX: Layout.liftedScale, y: Layout.liftedScale)
        }

        row.alpha = 0
        draggingRow = row
        liftedSnapshot = snapshot
        startIndex = index
        touchOffsetY = location.y - row.frame.minY
        setEnclosingScrollEnabled(false)
    }

    private func moveDragging(to location: CGPoint) {
        guard let stackView, let row = draggingRow, let snapshot = liftedSnapshot else { return }

        let maximumY = max(stackView.bounds.height - row.bounds.height, 0)
        snapshot.center.y = min(max(location.y - touchOffsetY, 0), maximumY) + row.bounds.height / 2
        moveRowIfNeeded(row, to: targetIndex(for: snapshot.center.y, in: stackView))
        autoScrollIfNeeded(location: location)
    }

    private func endDragging() {
        guard let stackView, let row = draggingRow, let snapshot = liftedSnapshot else { return }

        let endIndex = stackView.arrangedSubviews.firstIndex(of: row) ?? startIndex
        let move = MenuMove(sourceIndex: startIndex, destinationIndex: endIndex)
        draggingRow = nil
        liftedSnapshot = nil
        setEnclosingScrollEnabled(true)

        UIView.animate(withDuration: Layout.animationDuration) {
            snapshot.transform = .identity
            snapshot.frame = row.frame
        } completion: { [weak self] _ in
            snapshot.removeFromSuperview()
            row.alpha = 1
            guard move.sourceIndex != move.destinationIndex else { return }
            self?.onMove?(move)
        }
    }

    private func targetIndex(for centerY: CGFloat, in stackView: UIStackView) -> Int {
        let rows = stackView.arrangedSubviews
        let index = rows.firstIndex { centerY < $0.frame.maxY } ?? rows.count - 1
        return max(index, 0)
    }

    private func moveRowIfNeeded(_ row: UIView, to targetIndex: Int) {
        guard let stackView,
              let currentIndex = stackView.arrangedSubviews.firstIndex(of: row),
              currentIndex != targetIndex else { return }

        UIView.animate(withDuration: Layout.animationDuration) {
            stackView.removeArrangedSubview(row)
            stackView.insertArrangedSubview(row, at: targetIndex)
            stackView.layoutIfNeeded()
        }
    }

    private func autoScrollIfNeeded(location: CGPoint) {
        guard let stackView, let scrollView = enclosingScrollView else { return }

        let locationInScrollView = stackView.convert(location, to: scrollView)
        let visibleMinY = scrollView.contentOffset.y + scrollView.adjustedContentInset.top
        let visibleMaxY = scrollView.contentOffset.y + scrollView.bounds.height - scrollView.adjustedContentInset.bottom
        let minimumOffsetY = -scrollView.adjustedContentInset.top
        let maximumOffsetY = max(
            scrollView.contentSize.height - scrollView.bounds.height + scrollView.adjustedContentInset.bottom,
            minimumOffsetY
        )

        var offsetY = scrollView.contentOffset.y
        if locationInScrollView.y < visibleMinY + Layout.autoScrollEdgeInset {
            offsetY -= Layout.autoScrollStep
        } else if locationInScrollView.y > visibleMaxY - Layout.autoScrollEdgeInset {
            offsetY += Layout.autoScrollStep
        }
        scrollView.contentOffset.y = min(max(offsetY, minimumOffsetY), maximumOffsetY)
    }

    private func setEnclosingScrollEnabled(_ isEnabled: Bool) {
        guard let scrollView = enclosingScrollView else { return }

        if isEnabled {
            scrollView.isScrollEnabled = scrollViewWasScrollEnabled
        } else {
            scrollViewWasScrollEnabled = scrollView.isScrollEnabled
            scrollView.isScrollEnabled = false
        }
    }

    private var enclosingScrollView: UIScrollView? {
        var view = stackView?.superview
        while let current = view {
            if let scrollView = current as? UIScrollView {
                return scrollView
            }
            view = current.superview
        }
        return nil
    }
}
