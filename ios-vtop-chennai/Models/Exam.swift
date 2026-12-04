import Foundation

struct Exam: Codable, Identifiable, Hashable {
    let id: Int
    let courseId: Int
    /// Exam segment from schedule (e.g. FAT, CAT1) or legacy label.
    var title: String
    var startTime: Int64?  // Timestamp
    var endTime: Int64?    // Timestamp
    var venue: String?
    var seatLocation: String?
    var seatNumber: Int?

    var courseCode: String?
    var courseTitle: String?
    var examCategory: String?
    var examDateText: String?
    var sessionLabel: String?
    var reportingTimeText: String?
    var examTimeRangeText: String?
    var slotText: String?
    var classIdText: String?
    var courseTypeAbbrev: String?

    init(
        id: Int,
        courseId: Int,
        title: String,
        startTime: Int64? = nil,
        endTime: Int64? = nil,
        venue: String? = nil,
        seatLocation: String? = nil,
        seatNumber: Int? = nil,
        courseCode: String? = nil,
        courseTitle: String? = nil,
        examCategory: String? = nil,
        examDateText: String? = nil,
        sessionLabel: String? = nil,
        reportingTimeText: String? = nil,
        examTimeRangeText: String? = nil,
        slotText: String? = nil,
        classIdText: String? = nil,
        courseTypeAbbrev: String? = nil
    ) {
        self.id = id
        self.courseId = courseId
        self.title = title
        self.startTime = startTime
        self.endTime = endTime
        self.venue = venue
        self.seatLocation = seatLocation
        self.seatNumber = seatNumber
        self.courseCode = courseCode
        self.courseTitle = courseTitle
        self.examCategory = examCategory
        self.examDateText = examDateText
        self.sessionLabel = sessionLabel
        self.reportingTimeText = reportingTimeText
        self.examTimeRangeText = examTimeRangeText
        self.slotText = slotText
        self.classIdText = classIdText
        self.courseTypeAbbrev = courseTypeAbbrev
    }

    var startDate: Date? {
        if let startTime { return Date(timeIntervalSince1970: Double(startTime) / 1000) }
        guard let day = scheduleDay,
              let range = examTimeRangeText?.trimmingCharacters(in: .whitespacesAndNewlines),
              let match = range.range(of: #"^\d{1,2}:\d{2}(?:\s*[AaPp][Mm])?"#, options: .regularExpression) else { return nil }
        let start = String(range[match]).uppercased()
        let clock = start.trimmingCharacters(in: CharacterSet(charactersIn: " APM"))
        let parts = clock.split(separator: ":")
        guard parts.count == 2, var hour = Int(parts[0]), let minute = Int(parts[1]),
              (0..<60).contains(minute) else { return nil }
        if start.hasSuffix("AM") || start.hasSuffix("PM") {
            guard (1...12).contains(hour) else { return nil }
            hour = hour % 12 + (start.hasSuffix("PM") ? 12 : 0)
        } else {
            guard (0..<24).contains(hour),
                  range.range(of: #"[AaPp][Mm]"#, options: .regularExpression) == nil else { return nil }
        }
        return Self.campusCalendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)
    }

    var scheduleDay: Date? {
        if let startTime {
            return Self.campusCalendar.startOfDay(for: Date(timeIntervalSince1970: Double(startTime) / 1000))
        }
        guard let text = examDateText?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        let formatter = DateFormatter()
        formatter.calendar = Self.campusCalendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = Self.campusCalendar.timeZone
        for format in ["dd/MM/yyyy", "dd-MM-yyyy", "yyyy-MM-dd", "dd MMM yyyy", "dd MMMM yyyy", "dd-MMM-yyyy"] {
            formatter.dateFormat = format
            if let date = formatter.date(from: text) { return date }
        }
        return nil
    }

    private static var campusCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Kolkata") ?? .current
        return calendar
    }

    var endDate: Date? {
        guard let timestamp = endTime else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(timestamp / 1000))
    }

    var formattedStartTime: String? {
        guard let date = startDate else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMM yyyy, h:mm a"
        return formatter.string(from: date)
    }

    var formattedEndTime: String? {
        guard let date = endDate else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Exam, rhs: Exam) -> Bool {
        lhs.id == rhs.id
    }

    /// Timetable/catalog row when codes align (same idea as attendance).
    func matchingCatalogCourse(in courses: [Course]) -> Course? {
        let ac = (courseCode ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !ac.isEmpty {
            if let c = courses.first(where: {
                $0.code.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(ac) == .orderedSame
            }) {
                return c
            }
        }
        if courseId != 0, let c = courses.first(where: { $0.id == courseId }) {
            return c
        }
        return nil
    }
}
