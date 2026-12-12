import UIKit

import Common
import DesignSystem
import Model
import SnapKit

final class StoreMarginCell: BaseCollectionViewCell {
    private let dividerView: UIView = {
        let view = UIView()
        view.backgroundColor = Colors.gray0.color
        return view
    }()

    private var heightConstraint: Constraint?

    override func setup() {
        contentView.addSubview(dividerView)
    }

    override func bindConstraints() {
        dividerView.snp.makeConstraints {
            $0.edges.equalToSuperview()
            heightConstraint = $0.height.equalTo(8).constraint
        }
    }

    func bind(_ section: StoreMarginSection) {
        heightConstraint?.update(offset: section.height)
    }
}
