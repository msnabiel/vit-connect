import Charts
import SwiftUI

struct AcademicTrendsView: View {
    @EnvironmentObject private var dataManager: DataManager
    @State private var metric = AcademicTrendHistory.Metric.attendance
    @State private var semester: String?

    var body: some View {
        let history = AcademicTrendHistory.load(metric)
        let ids = Set(history.map(\.semester)).sorted()
        let active = semester.flatMap { ids.contains($0) ? $0 : nil } ??
            history.max(by: { $0.date < $1.date })?.semester
        let samples = history.filter { $0.semester == active }.sorted { $0.date < $1.date }
        List {
            Section {
                Picker("Measure", selection: $metric) {
                    ForEach(AcademicTrendHistory.Metric.allCases) { Text($0.title).tag($0) }
                }
                if !ids.isEmpty {
                    Picker("Semester", selection: Binding(get: { active }, set: { semester = $0 })) {
                        ForEach(ids, id: \.self) { id in Text(name(for: id)).tag(Optional(id)) }
                    }
                }
            }
            if samples.isEmpty {
                ContentUnavailableView("No history yet", systemImage: "chart.line.uptrend.xyaxis",
                                       description: Text("Refresh attendance or the marks report to begin recording history on this device."))
            } else {
                Section {
                    Chart(samples) { sample in
                        LineMark(x: .value("Date", sample.date), y: .value("Percent", sample.percentage))
                        PointMark(x: .value("Date", sample.date), y: .value("Percent", sample.percentage))
                    }
                    .chartYScale(domain: 0...100)
                    .frame(height: 180)
                    ForEach(samples.suffix(10).reversed()) { sample in
                        LabeledContent(sample.date.formatted(date: .abbreviated, time: .omitted),
                                       value: "\(sample.percentage.formatted(.number.precision(.fractionLength(1))))%")
                    }
                } header: {
                    Text("Recorded snapshots")
                } footer: {
                    Text(metric == .attendance
                         ? "Total attended classes divided by total recorded classes. Each day keeps its latest refresh."
                         : "Weighted marks earned divided by the available weight of posted assessments. The mix of posted assessments can change between snapshots.")
                }
            }
        }
        .listSectionSpacing(.compact)
        .navigationTitle("Academic Trends")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func name(for id: String) -> String {
        let terms = dataManager.semesters + dataManager.attendanceSemesterOptions + dataManager.marksReportSemesterOptions
        return terms.first { $0.id == id }?.name ?? id
    }
}
