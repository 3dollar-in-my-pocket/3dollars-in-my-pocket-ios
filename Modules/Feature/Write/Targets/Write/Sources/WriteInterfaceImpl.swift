import UIKit
import Combine
import CoreLocation

import DependencyInjection
import WriteInterface
import Model

public final class WriteInterfaceImpl: WriteInterface {
    public func getWriteAddressViewController(
        config: WriteAddressViewModelConfig,
        onSuccessWrite: @escaping ((String) -> Void)
    ) -> UIViewController {
        let viewModel = WriteAddressViewModel(config: config)
        let navigationViewModel = WriteNavigationViewModel()
        
        viewModel.output.finishWriteAddress
            .subscribe(navigationViewModel.input.finishWriteAddress)
            .store(in: &viewModel.cancellables)
        let viewController = WriteAddressViewController(viewModel: viewModel)
        let navigationController = WriteNavigationController(rootViewController: viewController, viewModel: navigationViewModel)
        
        navigationController.onSuccessWrite = { storeId in
            onSuccessWrite(storeId)
        }
        navigationController.modalPresentationStyle = .overCurrentContext
        return navigationController
    }
    
    public func createLocationSelectionViewController(
        address: String,
        location: CLLocation,
        onSelect: @escaping ((String, CLLocation) -> Void)
    ) -> UIViewController {
        let viewModel = WriteAddressViewModel(config: WriteAddressViewModelConfig(
            address: address,
            location: location,
            shouldSkipCheckingAround: true,
            purpose: .selectLocation
        ))
        let viewController = WriteAddressViewController(viewModel: viewModel)
        let navigationController = UINavigationController(rootViewController: viewController)
        navigationController.modalPresentationStyle = .fullScreen

        viewModel.output.finishWriteAddress
            .main
            .sink { [weak navigationController] (address: String, location: CLLocation) in
                navigationController?.dismiss(animated: true)
                onSelect(address, location)
            }
            .store(in: &viewModel.cancellables)
        return navigationController
    }

    public func createCategorySelectionViewController(
        config: CategorySelectionConfig,
        onSelect: @escaping (([StoreFoodCategoryResponse]) -> Void)
    ) -> UIViewController {
        let viewModel = WriteDetailCategoryBottomSheetViewModel(config: .init(
            categories: config.categories,
            selectedCategories: config.categories.filter { config.selectedCategoryIds.contains($0.categoryId) },
            selectionPolicy: .any
        ))

        viewModel.output.finishEditCategory
            .main
            .sink { onSelect($0) }
            .store(in: &viewModel.cancellables)
        return WriteDetailCategoryBottomSheetViewController(viewModel: viewModel)
    }

    public func createEditStoreViewModel(config: EditStoreViewModelConfig) -> EditStoreViewModelInterface {
        return EditStoreViewModel(config: config)
    }
    
    public func createEditStoreViewController(viewModel: EditStoreViewModelInterface) -> UIViewController {
        guard let viewModel = viewModel as? EditStoreViewModel else {
            return UIViewController(nibName: nil, bundle: nil)
        }
        
        return EditStoreViewController(viewModel: viewModel)
    }
}

public extension WriteInterfaceImpl {
    static func registerStoreInterface() {
        DIContainer.shared.container.register(WriteInterface.self) { _ in
            return WriteInterfaceImpl()
        }
    }
}
