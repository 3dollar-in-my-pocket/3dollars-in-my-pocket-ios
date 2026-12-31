import ProjectDescription
import ProjectDescriptionHelpers

let name = "MyPage"

let project = Project.makeFeatureModule(
    name: name,
    package: [
        .naverMap
    ],
    dependencies: [
        .Core.networking,
        .Core.common,
        .Core.model,
        .Core.dependencyInjection,
        .Core.designSystem,
        .Core.log,
        .Interface.appInterface,
        .Interface.myPageInterface,
        .Interface.storeInterface,
        .Interface.membershipInterface,
        .Interface.communityInterface,
        .Interface.writeInterface,
        .SPM.snapKit,
        .SPM.panModal,
        .Package.naverMap,
        .Package.deviceKit
    ],
    includeInterface: true,
    includeDemo: true
)
