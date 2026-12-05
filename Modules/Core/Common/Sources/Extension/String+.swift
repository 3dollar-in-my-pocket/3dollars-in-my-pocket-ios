// 린트 검증용 임시 주석
import Foundation
import UIKit

public extension String {
    func maxLength(length: Int) -> String {
        var string = self
        let nsString = string as NSString
        if nsString.length >= length {
            let substringRange = NSRange(
                location: 0,
                length: nsString.length > length ? length : nsString.length
            )
            string = nsString.substring(with: substringRange)
        }
        return  string
    }
    
    var numberOfLines: Int {
        return self.components(separatedBy: "\n").count
    }
    
    var isNotEmpty: Bool {
        return !isEmpty
    }

    var createdAtFormatted: String {
        let date = DateUtils.toDate(dateString: self)
        let timeDiff = abs(date.timeIntervalSinceNow)
        let second = Int(timeDiff)
        
        let minuteInSeconds = 60
        let hourInSeconds = 60 * minuteInSeconds
        let dayInSeconds = hourInSeconds * 24
        let twoDayInSeconds = dayInSeconds * 2
        
        
        switch second {
        case 0...minuteInSeconds:
            return "방금 전"
        case minuteInSeconds...hourInSeconds:
            let minutes = second / 60
            return "\(minutes)분 전"
        case hourInSeconds...dayInSeconds:
            let hour = second / hourInSeconds
            return "\(hour)시간 전"
        case dayInSeconds...twoDayInSeconds:
            let days = second / dayInSeconds
            return "\(days)일 전"
        default:
            let formattedDate = DateUtils.toString(date: date, format: "yyyy년MM월dd일")
            
            return formattedDate
            
        }
    }

    func toDate(format: String? = "yyyy-MM-dd'T'HH:mm:ss") -> Date? {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = format
        return dateFormatter.date(from: self)
    }

    func height(font: UIFont, width: CGFloat, lineHeight: CGFloat? = nil) -> CGFloat {
        let constraintRect = CGSize(width: width, height: .greatestFiniteMagnitude)
        var attributes: [NSAttributedString.Key: Any] = [.font: font]
        if let lineHeight {
            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.minimumLineHeight = lineHeight
            paragraphStyle.maximumLineHeight = lineHeight
            attributes[.paragraphStyle] = paragraphStyle
        }
        let boundingBox = self.boundingRect(with: constraintRect, options: .usesLineFragmentOrigin, attributes: attributes, context: nil)

        return ceil(boundingBox.size.height)
    }

    func width(font: UIFont, height: CGFloat) -> CGFloat {
        return NSAttributedString(string: self, attributes: [NSAttributedString.Key.font: font])
            .width(height: height)
    }

    func height(font: UIFont?, width: CGFloat, lineHeight: CGFloat? = nil) -> CGFloat {
        guard let font = font else { return .zero }
        let constraintRect = CGSize(width: width, height: .greatestFiniteMagnitude)
        var attributes: [NSAttributedString.Key: Any] = [.font: font as Any]
        if let lineHeight {
            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.minimumLineHeight = lineHeight
            paragraphStyle.maximumLineHeight = lineHeight
            attributes[.paragraphStyle] = paragraphStyle
        }
        let height = (self as NSString).boundingRect(
            with: constraintRect,
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: attributes,
            context: nil
        ).height

        return height
    }

    var htmlStripped: String {
        let withoutTags = replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        return withoutTags
            .decodingHTMLEntitiesWithAmpersandLastToKeepDoubleEscapes()
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func decodingHTMLEntitiesWithAmpersandLastToKeepDoubleEscapes() -> String {
        return self
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&amp;", with: "&")
    }

    var decimal: Int? {
        let trimmed = replacingOccurrences(of: ",", with: "")
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        let number = formatter.number(from: trimmed)
        return number?.intValue
    }
}
