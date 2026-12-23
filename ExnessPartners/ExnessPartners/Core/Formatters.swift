import Foundation

enum AppFormatters {

    static let usd: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.currencySymbol = "$"
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        formatter.locale = Locale(identifier: "en_US")
        return formatter
    }()

    static let usdCompact: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.currencySymbol = "$"
        formatter.maximumFractionDigits = 0
        formatter.locale = Locale(identifier: "en_US")
        return formatter
    }()

    static let number: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 2
        formatter.locale = Locale(identifier: "en_US")
        return formatter
    }()

    static let integer: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        formatter.locale = Locale(identifier: "en_US")
        return formatter
    }()

    static let dateTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy HH:mm"
        formatter.locale = Locale(identifier: "vi_VN")
        return formatter
    }()

    static let date: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy"
        formatter.locale = Locale(identifier: "vi_VN")
        return formatter
    }()

    static let apiDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()

    static func usdString(_ value: Double?) -> String {
        guard let value = value else { return "$0.00" }
        return usd.string(from: NSNumber(value: value)) ?? "$0.00"
    }

    static func usdSignedString(_ value: Double?) -> String {
        guard let value = value else { return "$0.00" }
        let prefix = value >= 0 ? "+" : "−"
        return prefix + usdString(abs(value))
    }

    static func numberString(_ value: Double?) -> String {
        guard let value = value else { return "0" }
        return number.string(from: NSNumber(value: value)) ?? "0"
    }

    static func intString(_ value: Int?) -> String {
        guard let value = value else { return "0" }
        return integer.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func dateTimeString(_ date: Date?) -> String {
        guard let date = date else { return "—" }
        return dateTime.string(from: date)
    }

    static func dateString(_ date: Date?) -> String {
        guard let date = date else { return "—" }
        return dateFormatterShort.string(from: date)
    }

    static let dateFormatterShort: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM"
        formatter.locale = Locale(identifier: "vi_VN")
        return formatter
    }()

    static func relativeTime(_ date: Date?) -> String {
        guard let date = date else { return "" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        formatter.locale = Locale(identifier: "vi_VN")
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
