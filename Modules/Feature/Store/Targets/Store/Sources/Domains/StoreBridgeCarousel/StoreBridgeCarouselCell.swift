import UIKit
import Common
import DesignSystem
import SnapKit
import Model

final class StoreBridgeCarouselCell: BaseCollectionViewCell {
    private let containerView = StoreBridgeCarouselView()
    private var viewModel: StoreBridgeCarouselViewModel?
    
    override func setup() {
        contentView.addSubview(containerView)
    }
    
    override func bindConstraints() {
        containerView.snp.makeConstraints {
            $0.edges.equalToSuperview()
        }
    }
    
    func bind(_ viewModel: StoreBridgeCarouselViewModel) {
        self.viewModel = viewModel
        containerView.bind(viewModel)
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        viewModel = nil
    }
}

extension StoreBridgeCarouselCell {
    enum Layout {
        static func height() -> CGFloat {
            let collectionViewHeight = StoreBridgeCarouselItemCell.Layout.size().height
            let topMarginWithTitleAndSpacing: CGFloat = 52
            let bottomMargin: CGFloat = 16
            return topMarginWithTitleAndSpacing + collectionViewHeight + bottomMargin
        }
    }
}

final class StoreBridgeCarouselView: BaseView {
    private let titleLabel: UILabel = {
        let titleLabel = UILabel()
        titleLabel.font = Fonts.bold.font(size: 16)
        titleLabel.textColor = Colors.gray100.color
        titleLabel.numberOfLines = 0
        return titleLabel
    }()

    private lazy var collectionView: UICollectionView = {
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: generateLayout())
        collectionView.backgroundColor = .clear
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.register([StoreBridgeCarouselItemCell.self])
        collectionView.dataSource = self
        collectionView.delegate = self
        return collectionView
    }()

    private var viewModel: StoreBridgeCarouselViewModel?

    private var collectionViewHeightConstraint: Constraint?

    override func setup() {
        addSubViews([titleLabel, collectionView])
    }

    override func bindConstraints() {
        titleLabel.snp.makeConstraints {
            $0.top.equalToSuperview().inset(16)
            $0.leading.equalToSuperview().inset(20)
            $0.trailing.equalToSuperview().inset(20)
        }

        collectionView.snp.makeConstraints {
            $0.top.equalTo(titleLabel.snp.bottom).offset(12)
            $0.leading.trailing.equalToSuperview()
            $0.bottom.equalToSuperview().inset(16)
        }
    }

    func bind(_ viewModel: StoreBridgeCarouselViewModel) {
        self.viewModel = viewModel
        
        if let headerTitle = viewModel.headerTitle {
            titleLabel.setSDText(headerTitle, customFont: Fonts.bold.font(size: 16))
        }
        
        updateCollectionViewHeight(items: viewModel.output.items)
        
        if collectionView.collectionViewLayout is UICollectionViewFlowLayout {
            collectionView.collectionViewLayout = generateLayout()
        }
        
        collectionView.reloadData()
    }
    
    private func updateCollectionViewHeight(items: [StoreImagePreviewCard]) {
        guard !items.isEmpty else { return }
        
        collectionViewHeightConstraint?.deactivate()
        collectionView.snp.makeConstraints {
            collectionViewHeightConstraint = $0.height.equalTo(StoreBridgeCarouselItemCell.Layout.size().height).constraint
        }
    }

    private func generateLayout() -> UICollectionViewLayout {
        let layout = WidthAdaptiveFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 12
        layout.sectionInset = .init(top: 0, left: 20, bottom: 0, right: 20)
        return layout
    }
}

extension StoreBridgeCarouselView: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return viewModel?.output.items.count ?? 0
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let item = viewModel?.output.items[safe: indexPath.item] else { return UICollectionViewCell() }
        let cell: StoreBridgeCarouselItemCell = collectionView.dequeueReusableCell(indexPath: indexPath)
        cell.bind(item: item)
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        viewModel?.input.didSelect.send(indexPath.item)
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        guard let item = viewModel?.output.items[safe: indexPath.item] else {
            return CGSize(width: 80, height: 136)
        }
        return StoreBridgeCarouselItemCell.Layout.size()
    }
}
