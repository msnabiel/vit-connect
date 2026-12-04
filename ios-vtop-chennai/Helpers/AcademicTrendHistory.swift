import Foundation

enum AcademicTrendHistory {
    enum Metric: String, CaseIterable, Identifiable {
        case attendance, assessments
        var id: String { rawValue }
        var title: String { self == .attendance ? "Attendance" : "Posted assessments" }
        var bucket: AppCacheSettings.VTOPBucket { self == .attendance ? .academic : .marksAndGrades }
        var filename: String { "trend_\(rawValue).json" }
    }

    struct Sample: Codable, Identifiable {
        let semester: String
        let date: Date
        let percentage: Double
        var id: Date { date }
    }

    static func load(_ metric: Metric) -> [Sample] {
        guard AppCacheSettings.activeRegisterNumber() != nil,
              AppCacheSettings.VTOPBucket.isEnabled(metric.bucket) else { return [] }
        return VTOPDiskCache.load([Sample].self, fileName: metric.filename) ?? []
    }

    static func recordAttendance(_ rows: [Attendance], semester: String) {
        let valid = rows.filter { $0.attended >= 0 && $0.total > 0 && $0.attended <= $0.total }
        record(.attendance, semester: semester, earned: valid.reduce(0) { $0 + Double($1.attended) },
               maximum: valid.reduce(0) { $0 + Double($1.total) })
    }

    static func recordAssessments(_ rows: [MarkReportRow], semester: String) {
        let valid = rows.filter {
            $0.status.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "present" &&
            $0.hasPostedWeightage == true && $0.weightagePercent.isFinite && $0.weightagePercent > 0 &&
            (0...$0.weightagePercent).contains($0.weightageMark)
        }
        record(.assessments, semester: semester, earned: valid.reduce(0) { $0 + $1.weightageMark },
               maximum: valid.reduce(0) { $0 + $1.weightagePercent })
    }

    static func clear(bucket: AppCacheSettings.VTOPBucket) {
        for metric in Metric.allCases where metric.bucket == bucket {
            VTOPDiskCache.removeFile(fileName: metric.filename)
        }
    }

    private static func record(_ metric: Metric, semester: String, earned: Double, maximum: Double) {
        guard !semester.isEmpty, maximum.isFinite, maximum > 0, earned.isFinite,
              AppCacheSettings.activeRegisterNumber() != nil,
              AppCacheSettings.VTOPBucket.isEnabled(metric.bucket) else { return }
        let calendar = Calendar.current
        let now = Date()
        var samples = load(metric)
        samples.removeAll { $0.semester == semester && calendar.isDate($0.date, inSameDayAs: now) }
        samples.append(Sample(semester: semester, date: now, percentage: 100 * (earned / maximum)))
        VTOPDiskCache.save(Array(samples.suffix(730)), fileName: metric.filename)
    }
}
