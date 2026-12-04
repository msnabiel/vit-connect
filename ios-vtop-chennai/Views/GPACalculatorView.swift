import SwiftUI

private enum GPAGrade: String, CaseIterable, Identifiable, Codable {
    case s = "S"
    case a = "A"
    case b = "B"
    case c = "C"
    case d = "D"
    case e = "E"
    case f = "F"
    case n = "N"

    var id: String { rawValue }
    var points: Double {
        switch self {
        case .s: return 10
        case .a: return 9
        case .b: return 8
        case .c: return 7
        case .d: return 6
        case .e: return 5
        case .f, .n: return 0
        }
    }
}

private struct GPACourseInput: Identifiable, Codable {
    let id: UUID
    var name: String
    var creditsText: String
    var grade: GPAGrade

    init(id: UUID = UUID(), name: String, creditsText: String, grade: GPAGrade) {
        self.id = id
        self.name = name
        self.creditsText = creditsText
        self.grade = grade
    }
}

private struct GPAScenario: Identifiable, Codable {
    var id = UUID()
    var name: String
    var courses: [GPACourseInput]
    var remainingCredits: String
    var target: String

    static func totals(_ courses: [GPACourseInput]) -> (credits: Double, points: Double) {
        courses.reduce(into: (credits: 0.0, points: 0.0)) { totals, course in
            guard let credits = Double(course.creditsText), credits.isFinite,
                  credits > 0, credits <= 100 else { return }
            totals.credits += credits
            totals.points += credits * course.grade.points
        }
    }
}

private enum GPAKeyboardFocus: Hashable {
    case courseName(UUID)
    case courseCredits(UUID)
    case remainingCredits
    case customTarget
}

struct GPACalculatorView: View {
    /// Shared label column width for HStack label | field rows.
    fileprivate static let fieldLabelMinWidth: CGFloat = 168

    @EnvironmentObject var dataManager: DataManager
    @EnvironmentObject private var auth: AuthenticationViewModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage("vtop_gpa_scenarios") private var storedScenarios = Data()
    @State private var scenarioName = ""
    @State private var courses: [GPACourseInput] = [
        GPACourseInput(name: "Course 1", creditsText: "3", grade: .a)
    ]
    @State private var remainingCreditsText = "60"
    @State private var customTargetText = "9.00"
    @FocusState private var keyboardFocus: GPAKeyboardFocus?

    private var semesterGPA: Double {
        let totals = GPAScenario.totals(courses)
        return totals.credits > 0 ? totals.points / totals.credits : 0
    }

    private var account: String {
        auth.username.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }

    private var allScenarios: [String: [GPAScenario]] {
        (try? JSONDecoder().decode([String: [GPAScenario]].self, from: storedScenarios)) ?? [:]
    }

    private var scenarios: [GPAScenario] { allScenarios[account] ?? [] }

    private var currentCGPA: Double { dataManager.studentProfile?.cgpa ?? 0 }
    private var completedCredits: Double { dataManager.studentProfile?.totalCredits ?? 0 }
    private var remainingCredits: Double { Double(remainingCreditsText) ?? 0 }
    private var suggestedCurrentSemesterCredits: Double? {
        if let reg = dataManager.studentProfile?.creditsRegistered, reg > 0 {
            return reg
        }
        let gpaCredits = GPAScenario.totals(courses).credits
        if gpaCredits > 0 {
            return gpaCredits
        }
        return nil
    }

    var body: some View {
        List {
            Section {
                ForEach($courses) { $course in
                    GPACourseInputRow(course: $course, keyboardFocus: $keyboardFocus)
                }
                .onDelete { courses.remove(atOffsets: $0) }

                Button {
                    courses.append(GPACourseInput(name: "Course \(courses.count + 1)", creditsText: "3", grade: .a))
                } label: {
                    Label("Add course", systemImage: "plus.circle")
                }

                HStack {
                    Text("Calculated GPA")
                    Spacer()
                    Text(String(format: "%.2f", semesterGPA))
                        .fontWeight(.semibold)
                }
            } header: {
                Text("Semester courses")
            }

            Section {
                TextField("Scenario name", text: $scenarioName)
                Button("Save current scenario") {
                    store(scenarios + [GPAScenario(
                        name: scenarioName.trimmingCharacters(in: .whitespacesAndNewlines), courses: courses,
                        remainingCredits: remainingCreditsText, target: customTargetText
                    )])
                    scenarioName = ""
                }
                .disabled(account.isEmpty || GPAScenario.totals(courses).credits == 0 ||
                          scenarioName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                ForEach(scenarios) { scenario in
                    Button {
                        courses = scenario.courses
                        remainingCreditsText = scenario.remainingCredits
                        customTargetText = scenario.target
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(scenario.name)
                            let totals = GPAScenario.totals(scenario.courses)
                            if totals.credits > 0 {
                                Text("Semester GPA \(totals.points / totals.credits, specifier: "%.2f")")
                                    .foregroundStyle(.secondary)
                                if completedCredits > 0, completedCredits.isFinite,
                                   currentCGPA.isFinite, (0...10).contains(currentCGPA) {
                                    let projected = (currentCGPA * completedCredits + totals.points) /
                                        (completedCredits + totals.credits)
                                    Text("Projected CGPA \(projected, specifier: "%.2f")")
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                .onDelete { offsets in
                    var updated = scenarios
                    updated.remove(atOffsets: offsets)
                    store(updated)
                }
            } header: {
                Text("Saved scenarios")
            } footer: {
                Text("Tap a scenario to load it. CGPA projections treat the planned credits as additional coursework.")
            }

            Section {
                LabeledContent("Current CGPA", value: dataManager.studentProfile == nil ? "Unavailable" : String(format: "%.2f", currentCGPA))
                LabeledContent("Completed credits", value: dataManager.studentProfile == nil ? "Unavailable" : String(format: "%.0f", completedCredits))
                inputLayout {
                    Text("Remaining credits to graduate")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(minWidth: dynamicTypeSize.isAccessibilitySize ? 0 : Self.fieldLabelMinWidth, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                    TextField("Credits", text: $remainingCreditsText)
                        .keyboardType(.decimalPad)
                        .focused($keyboardFocus, equals: .remainingCredits)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                Button {
                    applySuggestedRemainingCredits()
                } label: {
                    Label("Use current semester registered credits", systemImage: "wand.and.stars")
                }
                .disabled(suggestedCurrentSemesterCredits == nil)

                TargetNeedRow(
                    title: "Need for 9.00 CGPA",
                    requiredGPA: requiredGPA(for: 9.0)
                )
                TargetNeedRow(
                    title: "Need for 8.50 CGPA",
                    requiredGPA: requiredGPA(for: 8.5)
                )

                inputLayout {
                    Text("Custom target CGPA")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(minWidth: dynamicTypeSize.isAccessibilitySize ? 0 : Self.fieldLabelMinWidth, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                    TextField("e.g. 9.00", text: $customTargetText)
                        .keyboardType(.decimalPad)
                        .focused($keyboardFocus, equals: .customTarget)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                TargetNeedRow(
                    title: "Need for custom target",
                    requiredGPA: requiredGPA(for: Double(customTargetText) ?? 0)
                )
            } header: {
                Text("Quick targets")
            } footer: {
                Text("Uses VIT GPA logic: weighted by credits with S=10, A=9, ... E=5, F/N=0.")
            }
        }
        .listSectionSpacing(.compact)
        .navigationTitle("GPA Calculator")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: account) {
            courses = [GPACourseInput(name: "Course 1", creditsText: "3", grade: .a)]
            scenarioName = ""
            remainingCreditsText = "60"
            customTargetText = "9.00"
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    keyboardFocus = nil
                }
            }
        }
    }

    private func store(_ scenarios: [GPAScenario]) {
        guard !account.isEmpty else { return }
        var updated = allScenarios
        updated[account] = scenarios
        if let encoded = try? JSONEncoder().encode(updated) { storedScenarios = encoded }
    }

    private func requiredGPA(for targetCGPA: Double) -> Double? {
        guard dataManager.studentProfile != nil, targetCGPA.isFinite,
              (0...10).contains(targetCGPA), targetCGPA > 0,
              remainingCredits.isFinite, remainingCredits > 0 else { return nil }
        let needed = ((targetCGPA * (completedCredits + remainingCredits)) - (currentCGPA * completedCredits)) / remainingCredits
        return needed
    }

    private var inputLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
    }

    private func applySuggestedRemainingCredits() {
        guard let suggested = suggestedCurrentSemesterCredits else { return }
        remainingCreditsText = String(format: "%.0f", suggested)
    }
}

private struct GPACourseInputRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Binding var course: GPACourseInput
    var keyboardFocus: FocusState<GPAKeyboardFocus?>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            inputLayout {
                Text("Course name")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(minWidth: labelWidth, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                TextField("Name", text: $course.name)
                    .focused(keyboardFocus, equals: .courseName(course.id))
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            inputLayout {
                Text("Credits")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(minWidth: labelWidth, alignment: .leading)
                TextField("0", text: $course.creditsText)
                    .keyboardType(.decimalPad)
                    .focused(keyboardFocus, equals: .courseCredits(course.id))
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            HStack(alignment: .center, spacing: 12) {
                Text("Grade")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(minWidth: labelWidth, alignment: .leading)
                Picker("", selection: $course.grade) {
                    ForEach(GPAGrade.allCases) { grade in
                        Text("\(grade.rawValue) (\(Int(grade.points)))").tag(grade)
                    }
                }
                .pickerStyle(.menu)
                Spacer(minLength: 0)
            }
        }
        .padding(.vertical, 4)
    }

    private var labelWidth: CGFloat { dynamicTypeSize.isAccessibilitySize ? 0 : 120 }
    private var inputLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
    }
}

private struct TargetNeedRow: View {
    let title: String
    let requiredGPA: Double?

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            if let needed = requiredGPA {
                if needed > 10 {
                    Text("Not possible")
                        .foregroundStyle(.red)
                } else if needed < 0 {
                    Text("Already above target")
                        .foregroundStyle(.green)
                } else {
                    Text(String(format: "%.2f", needed))
                        .fontWeight(.semibold)
                }
            } else {
                Text("—")
                    .foregroundStyle(.secondary)
            }
        }
    }
}
