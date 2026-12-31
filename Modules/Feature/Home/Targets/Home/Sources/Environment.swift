import DesignSystem
import AppInterface
import MembershipInterface
import MyPageInterface
import StoreInterface
import WriteInterface
import DependencyInjection

typealias Fonts = DesignSystemFontFamily.Pretendard
typealias Colors = DesignSystemAsset.Colors
typealias Icons = DesignSystemAsset.Icons
typealias Assets = HomeAsset
typealias Strings = HomeStrings


final class Environment {
    static var appModuleInterface: AppModuleInterface {
        guard let appModuleInterface = DIContainer.shared.resolver.resolve(AppModuleInterface.self) else {
            fatalError("AppModuleInterface가 정의되지 않았습니다.")
        }
        
        return appModuleInterface
    }
    
    static var membershipInterface: MembershipInterface {
        guard let membershipInterface = DIContainer.shared.resolver.resolve(MembershipInterface.self) else {
            fatalError("MembershipInterface가 정의되지 않았습니다.")
        }
        
        return membershipInterface
    }
    
    static var storeInterface: StoreInterface {
        guard let storeInterface = DIContainer.shared.resolver.resolve(StoreInterface.self) else {
            fatalError("StoreInterface가 정의되지 않았습니다.")
        }
        
        return storeInterface
    }

    static var writeInterface: WriteInterface {
        guard let writeInterface = DIContainer.shared.resolver.resolve(WriteInterface.self) else {
            fatalError("WriteInterface가 정의되지 않았습니다.")
        }

        return writeInterface
    }

    static var myPageInterface: MyPageInterface {
        guard let myPageInterface = DIContainer.shared.resolver.resolve(MyPageInterface.self) else {
            fatalError("MyPageInterface가 정의되지 않았습니다.")
        }

        return myPageInterface
    }
}
