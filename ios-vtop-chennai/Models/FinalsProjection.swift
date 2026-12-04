import Foundation

enum FinalsProjection: Equatable {
    case invalid, reached, impossible, required(Double)

    init(earned: Double, target: Double, finalWeight: Double) {
        guard earned.isFinite, target.isFinite, finalWeight.isFinite,
              (0...100).contains(earned), (0...100).contains(target),
              finalWeight > 0, finalWeight <= 100,
              earned + finalWeight <= 100 else {
            self = .invalid
            return
        }
        let gap = target - earned
        if gap <= 0 {
            self = .reached
        } else if gap > finalWeight {
            self = .impossible
        } else {
            self = .required((gap / finalWeight * 100).rounded(.up))
        }
    }
}

struct FinalsCourse: Identifiable {
    let id: String
    let title: String
    let earned: Double?
    let finalWeight: Double?
    let exams: [Exam]

    var firstExam: Date {
        exams.compactMap { $0.startDate ?? $0.scheduleDay }.min() ?? .distantFuture
    }

    static func plan(
        semesterID: String, courses: [Course],
        marksSemesterID: String?, marks: [MarkReportRow],
        examsSemesterID: String?, exams: [Exam]
    ) -> [Self] {
        let marksByCode = Dictionary(grouping: semesterID == marksSemesterID ? marks : []) { code($0.courseCode) }
        let examsByCode = Dictionary(grouping: semesterID == examsSemesterID ? exams : []) { code($0.courseCode ?? "") }
        let coursesByCode = Dictionary(grouping: courses) { code($0.code) }
        let codes = Set(coursesByCode.keys).union(marksByCode.keys).union(examsByCode.keys)
        return codes.sorted().filter { !$0.isEmpty }.map { key in
            let rows = marksByCode[key] ?? []
            let finals = rows.filter { isFinal($0.markTitle) }
            let otherRows = rows.filter { !isFinal($0.markTitle) }
            let posted = otherRows.filter {
                let status = $0.status.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                return status == "present" &&
                    ($0.hasPostedWeightage ?? ($0.weightageMark > 0)) && $0.weightageMark.isFinite &&
                    $0.weightagePercent.isFinite && $0.weightagePercent > 0 &&
                    (0...$0.weightagePercent).contains($0.weightageMark)
            }
            let finalWeight = finals.count == 1 ? finals.first?.weightagePercent : nil
            return Self(
                id: key,
                title: coursesByCode[key]?.first?.title ?? rows.first?.courseTitle ?? examsByCode[key]?.first?.courseTitle ?? key,
                earned: posted.isEmpty ? nil : posted.reduce(0) { $0 + $1.weightageMark },
                finalWeight: finalWeight.flatMap { $0.isFinite && $0 > 0 && $0 <= 100 ? $0 : nil },
                exams: (examsByCode[key] ?? []).filter { isFinal($0.examCategory ?? "") || isFinal($0.title) }
            )
        }.sorted {
            $0.firstExam == $1.firstExam ? $0.id < $1.id : $0.firstExam < $1.firstExam
        }
    }

    private static func code(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }

    private static func isFinal(_ value: String) -> Bool {
        let words = value.lowercased().split { !$0.isLetter && !$0.isNumber }
        return words.contains("fat") || words.contains("fat1") || words.contains("final")
    }
}
