import UIKit
import XCTest

import Model
@testable import Home

final class HomeFilterSelectedCategoryChipTests: XCTestCase {
    private let categoryName = "과일 찹쌀떡"

    func test_TH1667_TC1_서버가_12_500을주면_선택칩글자가_간식종류칩과_같은폰트다() throws {
        let current = try makeCurrent(fontAttributes: "\"fontSize\": 12, \"fontWeight\": 500,")
        let selectedCell = HomeFilterCell()
        let categoriesCell = HomeFilterCell()

        selectedCell.bindSelectedCategory(chip: makeSelectedChip(), current: current, onClose: {})
        categoriesCell.bind(chip: try makeServerChip(text: categoryName))

        let selectedFont = try XCTUnwrap(renderedFont(in: selectedCell))
        let categoriesFont = try XCTUnwrap(renderedFont(in: categoriesCell))
        XCTAssertEqual(selectedFont.fontName, "Pretendard-Medium")
        XCTAssertEqual(selectedFont.pointSize, 12)
        XCTAssertEqual(selectedFont.fontName, categoriesFont.fontName)
        XCTAssertEqual(selectedFont.pointSize, categoriesFont.pointSize)
    }

    func test_TH1667_TC2_서버폰트로그린선택칩너비는_같은글자칩에_닫기버튼만큼만넓다() throws {
        let current = try makeCurrent(fontAttributes: "\"fontSize\": 12, \"fontWeight\": 500,")

        let selectedSize = HomeFilterCell.Layout.sizeForSelectedCategory(chip: makeSelectedChip(), current: current)
        let chipSize = HomeFilterCell.Layout.size(for: try makeServerChip(text: categoryName))

        let closeButtonWidth = HomeFilterCell.Layout.stackViewSpacing + HomeFilterCell.Layout.closeButtonSize
        XCTAssertEqual(selectedSize.width, chipSize.width + closeButtonWidth, accuracy: 1)
        XCTAssertEqual(selectedSize.height, HomeFilterCell.Layout.height)
    }

    func test_TH1667_TC3_서버폰트필드가없으면_기존기본폰트로그린다() throws {
        let current = try makeCurrent(fontAttributes: "")
        let cell = HomeFilterCell()

        cell.bindSelectedCategory(chip: makeSelectedChip(), current: current, onClose: {})

        let font = try XCTUnwrap(renderedFont(in: cell))
        XCTAssertEqual(font.fontName, HomeFilterCell.Layout.font.fontName)
        XCTAssertEqual(font.pointSize, HomeFilterCell.Layout.font.pointSize)
    }

    private func makeCurrent(fontAttributes: String) throws -> HomeFilterCurrentCategory {
        let json = """
        {
            "fontColor": "#FF8181",
            \(fontAttributes)
            "style": { "backgroundColor": "#FFEFEF", "border": { "color": "#FF8181", "width": 1.0 } },
            "clickLog": { "screenName": "home", "objectType": "button", "objectId": "cancel_category_filter", "eventType": "CLICK" }
        }
        """
        return try JSONDecoder().decode(HomeFilterCurrentCategory.self, from: Data(json.utf8))
    }

    private func makeSelectedChip() -> SDChip {
        SDChip(
            image: SDImage(url: "https://storage.threedollars.co.kr/app/category.png", style: SDImageStyle(width: 16, height: 16)),
            text: SDText(text: categoryName, isHtml: false, fontColor: "#FF8181"),
            style: nil
        )
    }

    private func makeServerChip(text: String) throws -> SDChip {
        let span = "<span style=\\\"font-size:12px; font-weight:500; color:#5A5A5A\\\">\(text)</span>"
        let json = """
        {
            "image": { "url": "https://storage.threedollars.co.kr/app/category.png", "style": { "width": 16.0, "height": 16.0 } },
            "text": { "text": "\(span)", "isHtml": true, "fontColor": "#5A5A5A" },
            "style": { "backgroundColor": "#FFFFFF", "border": { "color": "#D0D0D0", "width": 1.0 } }
        }
        """
        return try JSONDecoder().decode(SDChip.self, from: Data(json.utf8))
    }

    private func renderedFont(in cell: UICollectionViewCell) -> UIFont? {
        guard let label = firstLabel(in: cell.contentView),
              let attributedText = label.attributedText,
              attributedText.length > 0 else { return nil }
        return attributedText.attribute(.font, at: 0, effectiveRange: nil) as? UIFont
    }

    private func firstLabel(in view: UIView) -> UILabel? {
        for subview in view.subviews {
            if let label = subview as? UILabel { return label }
            if let label = firstLabel(in: subview) { return label }
        }
        return nil
    }
}
