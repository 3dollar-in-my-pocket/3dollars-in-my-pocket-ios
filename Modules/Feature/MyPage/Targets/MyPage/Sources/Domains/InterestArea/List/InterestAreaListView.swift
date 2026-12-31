import UIKit

import Common
import DesignSystem

import SnapKit

final class InterestAreaListView: BaseView {
    let top = Top(theme: .dark, title: Strings.InterestAreaList.title)

    let collectionView: UICollectionView = {
        let layout = WidthAdaptiveFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumLineSpacing = 0
        layout.minimumInteritemSpacing = 0
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .clear
        collectionView.contentInset = .init(top: 0, left: 0, bottom: 24, right: 0)
        collectionView.register([
            InterestAreaHeaderCell.self,
            InterestAreaCell.self,
            InterestAreaEmptyCell.self,
            InterestAreaFooterCell.self
        ])
        return collectionView
    }()

    override func setup() {
        backgroundColor = Colors.gray100.color
        addSubViews([top, collectionView])
    }

    override func bindConstraints() {
        top.snp.makeConstraints {
            $0.top.leading.trailing.equalTo(safeAreaLayoutGuide)
        }

        collectionView.snp.makeConstraints {
            $0.top.equalTo(top.snp.bottom)
            $0.leading.trailing.equalTo(safeAreaLayoutGuide)
            $0.bottom.equalToSuperview()
        }
    }
}
