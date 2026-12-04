import Foundation
import Testing
@testable import VIT_Connect

struct FinalsPlanTests {
    @Test func portalExamTimeUsesChennaiTimeAndRejectsAmbiguousRanges() {
        let exam = Exam(id: 1, courseId: 0, title: "FAT", examDateText: "05-Dec-2026",
                        examTimeRangeText: "02:30 PM - 05:30 PM")
        let expected = ISO8601DateFormatter().date(from: "2026-12-05T09:00:00Z")
        #expect(exam.startDate == expected)
        let ambiguous = Exam(id: 2, courseId: 0, title: "FAT", examDateText: "05-Dec-2026",
                             examTimeRangeText: "02:30 - 05:30 PM")
        #expect(ambiguous.scheduleDay != nil)
        #expect(ambiguous.startDate == nil)
    }

    @Test func finalsPlanSortsDatedCoursesBeforeUndatedCourses() {
        let later = Exam(id: 1, courseId: 0, title: "FAT", courseCode: "A", examDateText: "05-Dec-2026")
        let earlier = Exam(id: 2, courseId: 0, title: "FAT", courseCode: "B", examDateText: "03-Dec-2026")
        let undated = Exam(id: 3, courseId: 0, title: "FAT", courseCode: "C")
        let plan = FinalsCourse.plan(semesterID: "fall", courses: [], marksSemesterID: nil, marks: [],
                                     examsSemesterID: "fall", exams: [later, earlier, undated])
        #expect(plan.map(\.id) == ["B", "A", "C"])
    }

    @Test func requiredScoreAndBoundaryCases() {
        #expect(FinalsProjection(earned: 45, target: 70, finalWeight: 40) == .required(63))
        #expect(FinalsProjection(earned: 60, target: 60, finalWeight: 40) == .reached)
        #expect(FinalsProjection(earned: 20, target: 70, finalWeight: 40) == .impossible)
        #expect(FinalsProjection(earned: 70, target: 90, finalWeight: 40) == .invalid)
    }

    @Test func coursesMatchByNormalizedCodeWithinTheSelectedSemester() {
        let course = Course(id: 42, code: "CS101", title: "Systems", type: .theory, credits: 3, venue: "", faculty: "")
        let exam = Exam(id: 1, courseId: 0, title: "FAT", courseCode: " cs101 ")
        let postedZero = mark(id: 1, title: "CAT 1", weight: 15, posted: true)
        let final = mark(id: 2, title: "Final Assessment Test", weight: 40, posted: false)
        let matched = FinalsCourse.plan(semesterID: "fall", courses: [course],
                                       marksSemesterID: "fall", marks: [postedZero, final],
                                       examsSemesterID: "fall", exams: [exam])
        #expect(matched.count == 1)
        #expect(matched.first?.earned == 0)
        #expect(matched.first?.finalWeight == 40)
        #expect(matched.first?.exams == [exam])

        let mismatched = FinalsCourse.plan(semesterID: "spring", courses: [course],
                                          marksSemesterID: "fall", marks: [postedZero, final],
                                          examsSemesterID: "fall", exams: [exam])
        #expect(mismatched.first?.earned == nil)
        #expect(mismatched.first?.finalWeight == nil)
        #expect(mismatched.first?.exams.isEmpty == true)
    }

    @Test func missingMarksAndMultipleFinalsRequireManualInput() {
        let rows = [mark(id: 1, title: "CAT", weight: 15, posted: false),
                    mark(id: 2, title: "FAT", weight: 40, posted: false),
                    mark(id: 3, title: "Lab FAT", weight: 30, posted: false)]
        let matched = FinalsCourse.plan(semesterID: "fall", courses: [],
                                       marksSemesterID: "fall", marks: rows, examsSemesterID: nil, exams: [])
        #expect(matched.first?.earned == nil)
        #expect(matched.first?.finalWeight == nil)
    }

    private func mark(id: Int, title: String, weight: Double, posted: Bool) -> MarkReportRow {
        MarkReportRow(id: id, courseCode: "cs101", courseTitle: "Systems", markTitle: title, maxMark: 100,
                      weightagePercent: weight, scoredMark: 0, weightageMark: 0, status: "Present",
                      classAverage: nil, hasPostedWeightage: posted)
    }
}
