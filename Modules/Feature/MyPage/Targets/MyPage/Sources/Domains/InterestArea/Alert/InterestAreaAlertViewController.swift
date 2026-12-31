import UIKit
import Combine
import CoreLocation

import Common
import DesignSystem
import Model
import WriteInterface

import PanModal

final class InterestAreaAlertViewController: BaseViewController {
    private let alertView = InterestAreaAlertView()
    private let viewModel: InterestAreaAlertViewModel
    private var lastContentHeight: CGFloat = 0

    init(viewModel: InterestAreaAlertViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        view = alertView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        viewModel.input.viewDidLoad.send(())
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateSheetHeightIfNeeded()
    }

    override func bindEvent() {
        alertView.closeButton.controlPublisher(for: .touchUpInside)
            .main
            .sink { [weak self] _ in self?.dismiss(animated: true) }
            .store(in: &cancellables)
    }

    override func bindViewModelInput() {
        alertView.changeLocationButton.controlPublisher(for: .touchUpInside)
            .mapVoid
            .eraseToAnyPublisher()
            .throttleClick()
            .subscribe(viewModel.input.didTapChangeLocation)
            .store(in: &cancellables)

        alertView.saveButton.controlPublisher(for: .touchUpInside)
            .mapVoid
            .eraseToAnyPublisher()
            .throttleClick()
            .subscribe(viewModel.input.didTapSave)
            .store(in: &cancellables)

        alertView.didTapSnackChip
            .subscribe(viewModel.input.didTapSnackChip)
            .store(in: &cancellables)

        alertView.didTapRadiusChip
            .subscribe(viewModel.input.didTapRadius)
            .store(in: &cancellables)

        alertView.didTapTurnOnPush
            .subscribe(viewModel.input.didTapTurnOnPush)
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
            .mapVoid
            .subscribe(viewModel.input.didBecomeActive)
            .store(in: &cancellables)
    }

    override func bindViewModelOutput() {
        viewModel.output.viewData
            .main
            .withUnretained(self)
            .sink { (owner: InterestAreaAlertViewController, viewData: InterestAreaAlertViewData) in
                owner.alertView.bind(viewData)
                owner.view.setNeedsLayout()
            }
            .store(in: &cancellables)

        viewModel.output.route
            .main
            .withUnretained(self)
            .sink { (owner: InterestAreaAlertViewController, route: InterestAreaAlertViewModel.Route) in
                owner.handleRoute(route)
            }
            .store(in: &cancellables)
    }

    private func updateSheetHeightIfNeeded() {
        guard alertView.scrollView.bounds.width > 0 else { return }
        let contentHeight = alertView.contentHeight()
        guard abs(contentHeight - lastContentHeight) > 0.5 else { return }
        lastContentHeight = contentHeight

        DispatchQueue.main.async { [weak self] in
            guard let self, isBeingDismissed.isNot else { return }
            panModalSetNeedsLayoutUpdate()
            panModalTransition(to: .shortForm)
        }
    }
}

extension InterestAreaAlertViewController {
    private func handleRoute(_ route: InterestAreaAlertViewModel.Route) {
        switch route {
        case .dismiss:
            dismiss(animated: true)
        case .presentSignin:
            presentSignin()
        case .openAppSetting:
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            UIApplication.shared.open(url)
        case .presentLocationSelection(let address, let location):
            presentLocationSelection(address: address, location: location)
        case .presentCategorySelection(let config):
            presentCategorySelection(config)
        case .showErrorAlert(let error):
            showErrorAlert(error: error)
        case .toast(let message):
            ToastManager.shared.show(message: message)
        }
    }

    private func presentSignin() {
        let viewController = Environment.membershipInterface.createSigninAnonymousViewController { [weak self] in
            self?.viewModel.input.didSignin.send(())
        }
        viewController.modalPresentationStyle = .overFullScreen
        present(viewController, animated: true)
    }

    private func presentLocationSelection(address: String, location: LocationResponse) {
        let viewController = Environment.writeInterface.createLocationSelectionViewController(
            address: address,
            location: location.toCLLocation
        ) { [weak self] _, location in
            self?.viewModel.input.didSelectLocation.send(LocationResponse(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            ))
        }
        present(viewController, animated: true)
    }

    private func presentCategorySelection(_ config: CategorySelectionConfig) {
        let viewController = Environment.writeInterface.createCategorySelectionViewController(config: config) { [weak self] categories in
            self?.viewModel.input.didSelectCategories.send(categories)
        }
        guard let panModalViewController = viewController as? (UIViewController & PanModalPresentable) else { return }
        presentPanModal(panModalViewController)
    }
}

extension InterestAreaAlertViewController: PanModalPresentable {
    var panScrollable: UIScrollView? {
        alertView.scrollView
    }

    var shortFormHeight: PanModalHeight {
        .contentHeight(lastContentHeight)
    }

    var longFormHeight: PanModalHeight {
        shortFormHeight
    }

    var cornerRadius: CGFloat {
        20
    }

    var showDragIndicator: Bool {
        false
    }
}
