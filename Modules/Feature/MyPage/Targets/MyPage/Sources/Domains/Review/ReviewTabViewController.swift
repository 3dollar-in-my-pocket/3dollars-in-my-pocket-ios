import UIKit
import Combine

import DesignSystem
import Common
import Log
import Model

final class ReviewTabViewController: BaseViewController {
    override var screenName: ScreenName {
        return viewModel.output.screenName
    }

    private lazy var myPageNavigationBar = Top(theme: .dark, title: "내가 쓴 리뷰")
    private let storeReviewListViewController = StoreReviewListViewController()

    private let viewModel: ReviewTabViewModel

    init(viewModel: ReviewTabViewModel) {
        self.viewModel = viewModel

        super.init(nibName: nil, bundle: nil)

        hidesBottomBarWhenPushed = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        setupUI()

        viewModel.input.firstLoad.send()
    }

    private func setupUI() {
        view.backgroundColor = Colors.gray100.color

        view.addSubview(myPageNavigationBar)
        myPageNavigationBar.snp.makeConstraints {
            $0.top.equalTo(view.safeAreaLayoutGuide)
            $0.leading.trailing.equalToSuperview()
        }

        setupStoreReviewList()
    }

    private func setupStoreReviewList() {
        addChild(storeReviewListViewController)
        view.addSubview(storeReviewListViewController.view)
        storeReviewListViewController.view.snp.makeConstraints {
            $0.top.equalTo(myPageNavigationBar.snp.bottom)
            $0.leading.trailing.equalToSuperview()
            $0.bottom.equalTo(view.safeAreaLayoutGuide)
        }
        storeReviewListViewController.didMove(toParent: self)
    }

    override func bindEvent() {
        super.bindEvent()

        myPageNavigationBar.backButton
            .controlPublisher(for: .touchUpInside)
            .main
            .withUnretained(self)
            .sink { owner, _ in
                owner.navigationController?.popViewController(animated: true)
            }
            .store(in: &cancellables)

        viewModel.output.route
            .main
            .withUnretained(self)
            .sink { _, route in
                switch route {
                case .none: break
                }
            }
            .store(in: &cancellables)

        viewModel.output.showErrorAlert
            .main
            .withUnretained(self)
            .sink { (owner: ReviewTabViewController, error: Error) in
                owner.showErrorAlert(error: error)
            }
            .store(in: &cancellables)
    }
}
