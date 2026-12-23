import Foundation
import UIKit
import UserNotifications

/// Local notification helper — used to alert the user the moment a new
/// commission lands, even when the app is in the background.
enum NotificationManager {

    static func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                    continuation.resume(returning: granted)
                }
        }
    }

    static func authorizationStatus() async -> UNAuthorizationStatus {
        await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                continuation.resume(returning: settings.authorizationStatus)
            }
        }
    }

    static func sendCommissionNotification(amount: Double, date: Date?, clientAccount: String? = nil) {
        let content = UNMutableNotificationContent()
        content.title = "💰 Hoa hồng mới!"
        var body = "Bạn vừa nhận +\(AppFormatters.usdString(amount))"
        if let clientAccount = clientAccount, !clientAccount.isEmpty {
            body += " từ client \(clientAccount)"
        }
        if let date = date {
            body += " • \(AppFormatters.dateTimeString(date))"
        }
        content.body = body
        content.sound = .default
        content.interruptionLevel = .active

        let request = UNNotificationRequest(
            identifier: "commission-\(UUID().uuidString)",
            content: content,
            trigger: nil // immediate
        )
        UNUserNotificationCenter.current().add(request) { _ in }
    }

    static func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "🔔 Thông báo thử"
        content.body = "Đây là thông báo thử từ Exness Partners. Bạn sẽ nhận thông báo ngay khi có hoa hồng mới."
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: "test-\(UUID().uuidString)",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        UNUserNotificationCenter.current().add(request) { _ in }
    }

    static func clearBadge() {
        if #available(iOS 16.0, *) {
            UNUserNotificationCenter.current().setBadgeCount(0) { _ in }
        } else {
            DispatchQueue.main.async {
                UIApplication.shared.applicationIconBadgeNumber = 0
            }
        }
    }
}
