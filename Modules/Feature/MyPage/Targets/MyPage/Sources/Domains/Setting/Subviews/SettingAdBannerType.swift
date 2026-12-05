import UIKit

enum SettingAdBannerType {
    case selfPromotion

    case bossAppPromotion
    
    var title: String {
        switch self {
        case .selfPromotion:
            return Strings.Setting.Ad.Normal.title
        case .bossAppPromotion:
            return Strings.Setting.Ad.Boss.title
        }
    }
    
    var titleColor: UIColor {
        switch self {
        case .selfPromotion:
            return Colors.mainPink.color
        case .bossAppPromotion:
            return Colors.mainGreen.color
        }
    }
    
    var description: String {
        switch self {
        case .selfPromotion:
            return Strings.Setting.Ad.Normal.description
        case .bossAppPromotion:
            return Strings.Setting.Ad.Boss.description
        }
    }
    
    var bannerImage: UIImage {
        switch self {
        case .selfPromotion:
            return Images.imageBannerNormal.image
        case .bossAppPromotion:
            return Images.imageBannerBoss.image
        }
    }
    
    var url: String {
        switch self {
        case .selfPromotion:
            return "https://massive-iguana-121.notion.site/3-ff344e306d0c4417973daee8792cfe4d"
        case .bossAppPromotion:
            return "https://massive-iguana-121.notion.site/3-28c7ad52990e809caba2fb2040677a2a?pvs=74"
        }
    }
}
