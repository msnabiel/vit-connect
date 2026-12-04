import Charts
import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

struct AcademicReportView: View {
    @EnvironmentObject private var dataManager: DataManager
    @State private var selectedTerms: Set<String> = []
    @State private var includeCourses = false

    private struct Term: Identifiable {
        var id: String
        var rows: [GradeHistoryCourseRow]

        var estimatedGPA: Double? {
            let grades: [String: Double] = ["S": 10, "A": 9, "B": 8, "C": 7,
                                             "D": 6, "E": 5, "F": 0, "N": 0]
            let result = rows.reduce(into: (credits: 0.0, points: 0.0)) { totals, row in
                let grade = row.grade.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                guard let points = grades[grade], let credits = row.credits,
                      credits.isFinite, credits > 0, credits <= 100 else { return }
                totals.credits += credits
                totals.points += credits * points
            }
            return result.credits > 0 ? result.points / result.credits : nil
        }
    }

    private struct ShareCard: Transferable {
        var data: Data

        static var transferRepresentation: some TransferRepresentation {
            DataRepresentation(exportedContentType: .png) { $0.data }
        }
    }

    private var terms: [Term] {
        let rows = dataManager.gradeHistoryRows
        let groups = Dictionary(grouping: rows, by: \.sectionTitle)
        var seen = Set<String>()
        return rows.compactMap { row in
            guard seen.insert(row.sectionTitle).inserted, let group = groups[row.sectionTitle] else { return nil }
            return Term(id: row.sectionTitle, rows: group)
        }
    }

    var body: some View {
        let available = terms
        let selected = available.filter { selectedTerms.contains($0.id) }
        List {
            if available.isEmpty {
                ContentUnavailableView("No grade history", systemImage: "chart.bar",
                                       description: Text("Sync your grade history to see term estimates."))
            } else {
                Section {
                    Chart(available) { term in
                        if let gpa = term.estimatedGPA {
                            BarMark(x: .value("Term", term.id), y: .value("Estimated GPA", gpa))
                                .accessibilityLabel(term.id)
                                .accessibilityValue(gpa.formatted(.number.precision(.fractionLength(2))))
                        }
                    }
                    .chartYScale(domain: 0...10)
                    .chartXAxis(.hidden)
                    .frame(height: 150)
                    ForEach(available) { term in
                        LabeledContent(term.id, value: gpaText(term))
                    }
                } header: {
                    Text("Term estimates")
                } footer: {
                    Text("Calculated from recognized letter grades and positive credits in cached grade history. Official GPA can differ.")
                }
                Section("Include in export") {
                    ForEach(available) { term in
                        Toggle(term.id, isOn: Binding {
                            selectedTerms.contains(term.id)
                        } set: { included in
                            if included { selectedTerms.insert(term.id) }
                            else { selectedTerms.remove(term.id) }
                        })
                    }
                    Toggle("Include course codes and grades", isOn: $includeCourses)
                }
                if !selected.isEmpty {
                    Section("Export preview") {
                        let report = reportText(selected)
                        Text(report)
                            .textSelection(.enabled)
                            .accessibilityIdentifier("academic-report-preview")
                        ShareLink(item: report) {
                            Label("Share report text", systemImage: "square.and.arrow.up")
                        }
                        if let card = makeCard(selected) {
                            ShareLink(item: card, preview: SharePreview("Academic summary")) {
                                Label("Share GPA summary card", systemImage: "photo")
                            }
                        }
                    }
                }
            }
        }
        .listSectionSpacing(.compact)
        .navigationTitle("Academic Report")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func gpaText(_ term: Term) -> String {
        term.estimatedGPA?.formatted(.number.precision(.fractionLength(2))) ?? "Unavailable"
    }

    private func reportText(_ selected: [Term]) -> String {
        var lines = ["Academic report", "Estimated GPA from cached grade history"]
        for term in selected {
            lines.append("\(term.id) · \(gpaText(term))")
            if includeCourses {
                lines += term.rows.map { "\($0.courseCode): \($0.grade)" }
            }
        }
        return lines.joined(separator: "\n")
    }

    @MainActor private func makeCard(_ selected: [Term]) -> ShareCard? {
        let content = VStack(alignment: .leading, spacing: 12) {
            Text("Academic summary").font(.title2.bold())
            Text("Estimated GPA from cached grade history").font(.subheadline)
            ForEach(selected) { term in
                HStack(alignment: .firstTextBaseline) {
                    Text(term.id)
                    Spacer()
                    Text(gpaText(term)).monospacedDigit().bold()
                }
            }
        }
        .padding(24)
        .frame(width: 360, alignment: .leading)
        .foregroundStyle(.black)
        .background(Color.white)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 2
        return renderer.uiImage?.pngData().map { ShareCard(data: $0) }
    }
}
