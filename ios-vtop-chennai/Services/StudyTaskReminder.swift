import Foundation
import UserNotifications

enum StudyTaskReminder {
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        default: return false
        }
    }

    static func cancel(_ ids: [UUID]) {
        let identifiers = ids.map(identifier)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        center.removeDeliveredNotifications(withIdentifiers: identifiers)
    }

    static func update(_ task: StudentTodo) {
        cancel([task.id])
        guard !task.isCompleted, let day = task.dueDate, let minute = task.reminderMinute,
              (0..<1440).contains(minute) else { return }
        let calendar = Calendar.current
        guard let fire = calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: day),
              fire > .now else { return }
        let content = UNMutableNotificationContent()
        content.title = "Study task reminder"
        content.body = "Open Notes & To-Do to review your task."
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire),
            repeats: false
        )
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: identifier(task.id), content: content, trigger: trigger)
        )
    }

    private static func identifier(_ id: UUID) -> String { "vtop.study-task.\(id.uuidString)" }
}
