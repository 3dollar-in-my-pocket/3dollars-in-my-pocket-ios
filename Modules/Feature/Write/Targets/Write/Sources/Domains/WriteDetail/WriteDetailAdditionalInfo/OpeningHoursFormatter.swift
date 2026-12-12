import Foundation

import Common

enum OpeningHoursFormatter {
    static let pickerMinuteInterval = 10

    static func defaultPickerDate(now: Date, calendar: Calendar = .current) -> Date {
        let hour = calendar.dateComponents([.year, .month, .day, .hour], from: now)
        return calendar.date(from: hour) ?? now
    }

    static func string(from date: Date) -> String {
        let minute = Calendar.current.component(.minute, from: date)
        let format = minute == 0
            ? Strings.WriteAdditionalInfo.OpeningHours.dateFormat
            : Strings.WriteAdditionalInfo.OpeningHours.dateFormatWithMinute
        return date.toString(format: format)
    }
}
