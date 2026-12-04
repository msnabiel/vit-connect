import SwiftUI

struct FinalsPlanView: View {
    @EnvironmentObject private var dataManager: DataManager
    @EnvironmentObject private var auth: AuthenticationViewModel
    @AppStorage("vtop_finals_course_targets") private var saved = Data()
    @State private var chosenTerm: String?
    @State private var refreshing = false
    @State private var manual = FinalsInputs()

    private var terms: [Semester] {
        var seen = Set<String>()
        return ([dataManager.selectedSemester].compactMap { $0 } +
            dataManager.marksReportSemesterOptions + dataManager.examScheduleSemesterOptions)
            .filter { seen.insert($0.id).inserted }
    }

    private var term: String? {
        if let chosenTerm, terms.contains(where: { $0.id == chosenTerm }) { return chosenTerm }
        return terms.first?.id
    }

    var body: some View {
        List {
            if !terms.isEmpty {
                Section {
                    Picker("Semester", selection: Binding(get: { term }, set: { chosenTerm = $0 })) {
                        ForEach(terms) { Text($0.name).tag(Optional($0.id)) }
                    }
                    Button(refreshing ? "Refreshing…" : "Refresh marks and exams") {
                        Task { await refresh() }
                    }
                    .disabled(refreshing)
                    if let term, !refreshing,
                       dataManager.marksReportSemesterId != term || dataManager.examScheduleSemesterId != term {
                        Text("Some data for this semester is unavailable. Refresh while signed in, or enter scores manually.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } footer: {
                    if let term, let date = dataManager.finalsRefreshDate(for: term) {
                        Text("VTOP marks and exams · Refreshed \(date.formatted(date: .abbreviated, time: .shortened))")
                    } else {
                        Text("Source: VTOP marks and exams")
                    }
                }
            }
            if let term {
                Section {
                    let courses = dataManager.finalsCourses(for: term)
                    if courses.isEmpty {
                        Text("Refresh to load courses for this semester.")
                    }
                    ForEach(courses) { course in
                        courseRow(course, term: term)
                    }
                } header: {
                    Text("Course targets")
                } footer: {
                    Text("Based on posted marks. Tap a course to edit its target or fill in missing scores.")
                }
            }
            NavigationLink("Enter scores manually") {
                FinalsInputsView(title: "Score projection", earned: nil, weight: nil, inputs: $manual)
            }
        }
        .listSectionSpacing(.compact)
        .navigationTitle("Finals Plan")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if dataManager.marksReportSemesterOptions.isEmpty {
                await dataManager.loadMarksSemesterPicklist()
            }
            if dataManager.examScheduleSemesterOptions.isEmpty {
                await dataManager.loadExamScheduleSemesterPicklist()
            }
            if let term, dataManager.marksReportSemesterId != term || dataManager.examScheduleSemesterId != term {
                await refresh()
            }
        }
    }

    private func courseRow(_ course: FinalsCourse, term: String) -> some View {
        let account = auth.username.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let key = [account, term, course.id].joined(separator: "|")
        let inputs = Binding<FinalsInputs> {
            guard !account.isEmpty else { return FinalsInputs() }
            return decodeTargets()[key] ?? FinalsInputs()
        } set: { value in
            guard !account.isEmpty else { return }
            var targets = decodeTargets()
            targets[key] = value
            if let encoded = try? JSONEncoder().encode(targets) { saved = encoded }
        }
        return NavigationLink {
            FinalsInputsView(title: course.title, earned: course.earned, weight: course.finalWeight, inputs: inputs)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(course.id) · \(course.title)")
                if let target = inputs.wrappedValue.target {
                    Text("Target: \(target, format: .number)/100")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                let projection = inputs.wrappedValue.projection(earned: course.earned, weight: course.finalWeight)
                projectionLabel(projection)
                    .font(.subheadline)
                    .accessibilityIdentifier("finals-projection-\(course.id)")
                if case .required(let percent)? = projection, percent >= 80 {
                    Label("Requires 80% or more", systemImage: "exclamationmark.circle").font(.caption)
                } else if case .impossible? = projection {
                    Label("Review this target", systemImage: "exclamationmark.triangle").font(.caption)
                }
                ForEach(course.exams) { exam in
                    Text(exam.formattedStartTime ?? exam.examDateText ?? "Final date unavailable")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func decodeTargets() -> [String: FinalsInputs] {
        (try? JSONDecoder().decode([String: FinalsInputs].self, from: saved)) ?? [:]
    }

    @MainActor private func refresh() async {
        guard let term, !refreshing else { return }
        refreshing = true
        defer { refreshing = false }
        await dataManager.refreshMarksReport(for: term)
        await dataManager.refreshExamSchedule(for: term)
    }
}

private struct FinalsInputs: Codable {
    var earned: Double?
    var target: Double? = 70
    var weight: Double?

    func projection(earned syncedEarned: Double?, weight syncedWeight: Double?) -> FinalsProjection? {
        guard let earned = earned ?? syncedEarned, let target, let weight = weight ?? syncedWeight else { return nil }
        return FinalsProjection(earned: earned, target: target, finalWeight: weight)
    }
}

private struct FinalsInputsView: View {
    let title: String
    let earned: Double?
    let weight: Double?
    @Binding var inputs: FinalsInputs

    var body: some View {
        Form {
            Section {
                TextField("Target course total out of 100", value: $inputs.target, format: .number)
                TextField("Weighted points before the final", value: $inputs.earned, format: .number,
                          prompt: earned.map { Text($0.formatted()) })
                TextField("Final weight in percentage points", value: $inputs.weight, format: .number,
                          prompt: weight.map { Text($0.formatted()) })
                if earned != nil || weight != nil {
                    Button("Clear overrides") {
                        inputs.earned = nil
                        inputs.weight = nil
                    }
                }
            } footer: {
                Text("Leave the subtotal and final weight blank to use the synced values where available.")
            }
            .keyboardType(.decimalPad)
            Section {
                projectionLabel(inputs.projection(earned: earned, weight: weight))
            } header: {
                Text("Required final score")
            } footer: {
                Text("This estimates a weighted total. Letter grades and exam eligibility depend on course rules.")
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private func projectionLabel(_ projection: FinalsProjection?) -> Text {
    switch projection {
    case nil: Text("Enter the missing scores or weights")
    case .invalid?: Text("Check the target, subtotal, and final weight")
    case .reached?: Text("Weighted target already reached")
    case .impossible?: Text("Target requires more than full marks")
    case .required(let percent)?: Text("Aim for at least \(percent, format: .number)% on the final")
    }
}
