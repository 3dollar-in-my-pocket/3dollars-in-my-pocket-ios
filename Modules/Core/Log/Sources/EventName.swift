import Foundation

public enum EventName: String, Sendable {
    case click = "click"
    case impression = "impression"

    case clickStore = "click_store"
    case clickLike = "click_like"

    case clickSignInApple = "click_sign_in_apple"
    case clickSignInKakao = "click_sign_in_kakao"
    case clickSignInAnonymous = "click_sign_in_anonymous"
    case homeReopen = "home_reopen"

    case clickSignUp = "click_sign_up"

    case clickVisit = "click_visit"
    case clickCurrentLocation = "click_current_location"
    case clickMarker = "click_marker"
    case clickAddressField = "click_address_field"
    case clickCategoryFilter = "click_category_filter"
    case clickBossFilter = "click_boss_filter"
    case clickSorting = "click_sorting"
    case clickAdCard = "click_ad_card"
    case clickAdMarker = "click_ad_marker"
    case clickAddress = "click_address"
    case clickRecentActivityFilter = "click_recent_activity_filter"

    case clickCategory = "click_category"
    case clickAdBanner = "click_ad_banner"
    case clickAdCategory = "click_ad_category"

    case clickOnlyVisit = "click_only_visit"

    case clickNotShowToday = "click_not_show_today"
    case clickClose = "click_close"

    case clickSetAddress = "click_set_address"
    case clickAddressOk = "click_address_ok"
    case clickWriteStore = "click_write_store"

    case clickBottomButton = "click_bottom_button"

    case clickFavorite = "click_favorite"
    case clickReport = "click_report"
    case clickShare = "click_share"
    case clickNavigation = "click_navigation"
    case clickWriteReview = "click_write_review"
    case clickCopyAddress = "click_copy_address"
    case clickZoomMap = "click_zoom_map"

    case clickUpload = "click_upload"

    case clickSort = "click_sort"

    case clickReviewBottomButton = "click_review_bottom_button"

    case clickVisitSuccess = "click_visit_success"
    case clickVisitFail = "click_visit_fail"

    case clickSns = "click_sns"
    case clickCopyAccount = "click_copy_account"

    case clickPoll = "click_poll"
    case clickPollOption = "click_poll_option"
    case clickPollCategory = "click_poll_category"
    case clickDistrict = "click_district"
    case clickPopularFilter = "click_popular_filter"

    case clickCreatePoll = "click_create_poll"

    case clickDeleteReview = "click_delete_review"

    case clickMedal = "click_medal"
    case clickVisitedStore = "click_visited_store"
    case clickFavoritedStore = "click_favorited_store"
    case clickCoupon = "click_coupon"
    case clickMyPoll = "click_my_poll"
    case clickReview = "click_review"
    case clickEdit = "click_edit"
    case clickShareBookmark = "click_share_bookmark"

    case editStoreComplete = "edit_store_complete"

    case appReviewRequest = "app_review_request"
}
