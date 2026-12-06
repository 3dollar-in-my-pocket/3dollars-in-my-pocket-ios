import UIKit

import Common
import DesignSystem

final class StorePreviewCollapsedCoverView: BaseView {
    var onTap: (() -> Void)?

    override func setup() {
        backgroundColor = Colors.systemWhite.color
        alpha = 0
        isUserInteractionEnabled = false
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(didTap)))
    }

    func setVisible(_ isVisible: Bool) {
        isUserInteractionEnabled = isVisible
        let targetAlpha: CGFloat = isVisible ? 1 : 0
        guard alpha != targetAlpha else { return }
        UIView.animate(withDuration: 0.2) { [weak self] in
            self?.alpha = targetAlpha
        }
    }

    @objc private func didTap() {
        onTap?()
    }
}
