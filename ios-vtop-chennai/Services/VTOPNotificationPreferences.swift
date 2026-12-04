import Foundation

enum VTOPNotificationPreferences {
    static let classRemindersKey = "vtop_notifications_class_reminders"
    static let examRemindersKey = "vtop_notifications_exam_reminders"
    static let examReminderPresetKey = "vtop_notifications_exam_preset"

    enum ExamPreset: String, CaseIterable {
        case standard = "Day before and 1 hour"
        case early = "Two days before and 1 hour"
        case sameDay = "2 hours before"

        var hours: [Int] {
            switch self {
            case .standard: [24, 1]
            case .early: [48, 1]
            case .sameDay: [2]
            }
        }
    }

    static var examPreset: ExamPreset {
        UserDefaults.standard.string(forKey: examReminderPresetKey)
            .flatMap(ExamPreset.init(rawValue:)) ?? .standard
    }
    static let attendanceWarningsKey = "vtop_notifications_attendance_warnings"

    static var classRemindersEnabled: Bool {
        UserDefaults.standard.object(forKey: classRemindersKey) as? Bool ?? true
    }

    static var examRemindersEnabled: Bool {
        UserDefaults.standard.bool(forKey: examRemindersKey)
    }

    static var attendanceWarningsEnabled: Bool {
        UserDefaults.standard.bool(forKey: attendanceWarningsKey)
    }
}
