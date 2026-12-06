import XCTest

@testable import Store

final class StoreImageUploadLimitTests: XCTestCase {
    func test_TH1683_TC16_가게사진제보는_최대5장까지고를수있다() {
        XCTAssertEqual(UploadPhotoViewModel.UploadType.storeImage(storeId: 1).limitOfPhoto, 5)
    }

    func test_TH1683_TC16_리뷰사진제한은_설정값을그대로쓴다() {
        XCTAssertEqual(UploadPhotoViewModel.UploadType.reviewImage(limitOfPhoto: 10).limitOfPhoto, 10)
    }
}
