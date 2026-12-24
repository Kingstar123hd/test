import Foundation
import UserNotifications

/// A local notification at 9 am on the day something is due.
enum Reminders {
    static let category = "ITEM_DUE"
    static let doneAction = "DONE_TODAY"
    static let hour = 9

    static func start() {
        let done = UNNotificationAction(identifier: doneAction, title: "Done today", options: [])
        let due = UNNotificationCategory(
            identifier: category, actions: [done], intentIdentifiers: [], options: [])
        let center = UNUserNotificationCenter.current()
        center.setNotificationCategories([due])
        center.delegate = NotificationHandler.shared
    }

    static func cancel(_ uid: UUID) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [uid.uuidString])
        center.removeDeliveredNotifications(withIdentifiers: [uid.uuidString])
    }

    @MainActor
    static func sync(_ item: TrackedItem) {
        cancel(item.uid)
        let calendar = Calendar.current
        guard item.remind, item.everyDays > 0, let last = item.log.first,
              let dueDay = calendar.date(byAdding: .day, value: item.everyDays, to: last),
              let fireDate = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: dueDay),
              fireDate > Date()
        else { return }

        let content = UNMutableNotificationContent()
        content.title = item.name
        content.body = "Last done \(DueStatus.count(item.everyDays)) ago."
        content.sound = .default
        content.categoryIdentifier = category

        let when = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let request = UNNotificationRequest(
            identifier: item.uid.uuidString,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false))

        Task {
            let center = UNUserNotificationCenter.current()
            // iOS only shows the prompt the first time; after that this returns the saved answer.
            let allowed = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            if allowed { try? await center.add(request) }
        }
    }
}

final class NotificationHandler: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationHandler()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let uid = UUID(uuidString: response.notification.request.identifier)
        let tappedDone = response.actionIdentifier == Reminders.doneAction
        Task { @MainActor in
            if tappedDone, let uid, let item = Store.item(uid) {
                Store.markDone(item)
            }
            completionHandler()
        }
    }
}
