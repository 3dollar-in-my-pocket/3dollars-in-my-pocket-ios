import UIKit
import Combine

import Common
import DesignSystem

import PanModal

final class InterestAreaListViewController: BaseViewController {
    private let listView = InterestAreaListView()
    private let viewModel: InterestAreaListViewModel
    private var items: [InterestAreaListItem] = []

    init(viewModel: InterestAreaListViewModel = InterestAreaListViewModel()) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)

        hidesBottomBarWhenPushed = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        view = listView
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        listView.collectionView.dataSource = self
        listView.collectionView.delegate = self
        viewModel.input.viewDidLoad.send(())
    }

    override func bindEvent() {
        listView.top.backButton.controlPublisher(for: .touchUpInside)
            .main
            .withUnretained(self)
            .sink { (owner: InterestAreaListViewController, _) in
                owner.navigationController?.popViewController(animated: true)
            }
            .store(in: &cancellables)
    }

    override func bindViewModelOutput() {
        viewModel.output.items
            .main
            .withUnretained(self)
            .sink { (owner: InterestAreaListViewController, items: [InterestAreaListItem]) in
                owner.items = items
                owner.listView.collectionView.reloadData()
            }
            .store(in: &cancellables)

        viewModel.output.route
            .main
            .withUnretained(self)
            .sink { (owner: InterestAreaListViewController, route: InterestAreaListViewModel.Route) in
                owner.handleRoute(route)
            }
            .store(in: &cancellables)
    }
}

extension InterestAreaListViewController {
    private func handleRoute(_ route: InterestAreaListViewModel.Route) {
        switch route {
        case .presentAlert(let viewModel):
            presentPanModal(InterestAreaAlertViewController(viewModel: viewModel))
        case .showErrorAlert(let error):
            showErrorAlert(error: error)
        }
    }
}

extension InterestAreaListViewController: UICollectionViewDataSource {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        items.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let item = items[safe: indexPath.item] else { return BaseCollectionViewCell() }

        switch item {
        case .header(let countText):
            let cell: InterestAreaHeaderCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(countText: countText)
            return cell
        case .area(let viewData):
            let cell: InterestAreaCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(viewData)
            cell.onTapDelete = { [weak self] in
                self?.viewModel.input.didTapDelete.send(viewData.interestAreaId)
            }
            return cell
        case .empty:
            let cell: InterestAreaEmptyCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            return cell
        case .footer:
            let cell: InterestAreaFooterCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            return cell
        }
    }
}

extension InterestAreaListViewController: UICollectionViewDelegateFlowLayout {
    func collectionView(
        _ collectionView: UICollectionView,
        layout collectionViewLayout: UICollectionViewLayout,
        sizeForItemAt indexPath: IndexPath
    ) -> CGSize {
        guard let item = items[safe: indexPath.item] else { return .zero }
        let height: CGFloat
        switch item {
        case .header:
            height = InterestAreaHeaderCell.Layout.height
        case .area:
            height = InterestAreaCell.Layout.height
        case .empty:
            height = InterestAreaEmptyCell.Layout.height
        case .footer:
            height = InterestAreaFooterCell.Layout.height
        }
        return CGSize(width: collectionView.bounds.width, height: height)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard case .area(let viewData) = items[safe: indexPath.item] else { return }
        viewModel.input.didTapArea.send(viewData.interestAreaId)
    }

    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        guard indexPath.item == items.count - 1 else { return }
        viewModel.input.willDisplayLast.send(())
    }
}
