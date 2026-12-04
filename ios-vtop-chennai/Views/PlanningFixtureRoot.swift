#if DEBUG && targetEnvironment(simulator)
import SwiftUI

struct PlanningFixtureRoot: View {
    let account: String
    @EnvironmentObject private var auth: AuthenticationViewModel
    @EnvironmentObject private var data: DataManager
    @State private var ready = false

    var body: some View {
        NavigationStack {
            if ready {
                List {
                    NavigationLink("Classes") { ProfileHubView(hub: .classes) }
                    NavigationLink("Performance") { ProfileHubView(hub: .performance) }
                }
                .navigationTitle("Planning fixtures")
            }
        }
        .onAppear {
            guard !ready else { return }
            let semester = Semester(id: "fixture-term", name: "Fixture semester")
            auth.username = "SIM-\(account)"
            data.selectedSemester = semester
            data.marksReportSemesterOptions = [semester]
            data.examScheduleSemesterOptions = [semester]
            data.marksReportSemesterId = semester.id
            data.examScheduleSemesterId = semester.id
            data.marksReportRows = [
                MarkReportRow(id: 1, courseCode: "CS101", courseTitle: "Systems", markTitle: "CAT",
                              maxMark: 100, weightagePercent: 60, scoredMark: 75, weightageMark: 45,
                              status: "Present", classAverage: nil, hasPostedWeightage: true),
                MarkReportRow(id: 2, courseCode: "CS101", courseTitle: "Systems", markTitle: "FAT",
                              maxMark: 100, weightagePercent: 40, scoredMark: 0, weightageMark: 0,
                              status: "", classAverage: nil, hasPostedWeightage: false)
            ]
            data.exams = [Exam(id: 1, courseId: 0, title: "FAT", courseCode: "CS101",
                               examDateText: "05-Dec-2026", examTimeRangeText: "14:30 - 16:30")]
            data.attendance = [
                Attendance(id: 1, courseId: 1, attended: 15, total: 20, percentage: 75,
                           courseCode: "CS101", courseTitle: "Systems")
            ]
            data.gradeHistoryRows = [
                GradeHistoryCourseRow(id: 1, sectionTitle: "Fixture term 1", courseCode: "CS101",
                                      courseTitle: "Systems", credits: 3, grade: "A", examMonth: nil),
                GradeHistoryCourseRow(id: 2, sectionTitle: "Fixture term 2", courseCode: "CS102",
                                      courseTitle: "Networks", credits: 4, grade: "S", examMonth: nil)
            ]
            ready = true
        }
    }
}
#endif
