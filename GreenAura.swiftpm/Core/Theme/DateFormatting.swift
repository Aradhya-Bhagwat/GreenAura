import Foundation

/// Cached date formatters to avoid repeated allocations inside SwiftUI list/calendar loops.
enum DateFormatting {
    static let dayKey: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static let shortTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter
    }()

    static let weekdayShort: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter
    }()

    static let weekdayFull: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return formatter
    }()

    static let dayNumber: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd"
        return formatter
    }()

    static let longDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMMM yyyy"
        return formatter
    }()
}

extension Date {
    var dayKey: String {
        DateFormatting.dayKey.string(from: self)
    }

    var shortTimeString: String {
        DateFormatting.shortTime.string(from: self)
    }

    var weekdayShortString: String {
        DateFormatting.weekdayShort.string(from: self)
    }

    var weekdayFullString: String {
        DateFormatting.weekdayFull.string(from: self)
    }

    var dayNumberString: String {
        DateFormatting.dayNumber.string(from: self)
    }

    var longDateString: String {
        DateFormatting.longDate.string(from: self)
    }

    /// Preserved helper mapped to cached formatters for common formats.
    func format(_ format: String) -> String {
        switch format {
        case "yyyy-MM-dd": return dayKey
        case "h:mm a": return shortTimeString
        case "EEE": return weekdayShortString
        case "dd": return dayNumberString
        case "dd MMMM yyyy": return longDateString
        default:
            let formatter = DateFormatter()
            formatter.dateFormat = format
            return formatter.string(from: self)
        }
    }
}
