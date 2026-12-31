import UIKit
import Combine
import CoreLocation

import Model

public protocol WriteInterface {
    func getWriteAddressViewController(
        config: WriteAddressViewModelConfig,
        onSuccessWrite: @escaping ((String) -> Void)
    ) -> UIViewController
    
    func createLocationSelectionViewController(
        address: String,
        location: CLLocation,
        onSelect: @escaping ((String, CLLocation) -> Void)
    ) -> UIViewController

    func createCategorySelectionViewController(
        config: CategorySelectionConfig,
        onSelect: @escaping (([StoreFoodCategoryResponse]) -> Void)
    ) -> UIViewController

    func createEditStoreViewModel(config: EditStoreViewModelConfig) -> EditStoreViewModelInterface
    
    func createEditStoreViewController(viewModel: EditStoreViewModelInterface) -> UIViewController
}
