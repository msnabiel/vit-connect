import SwiftUI

struct AttendancePlannerView: View {
    @EnvironmentObject private var auth: AuthenticationViewModel

    var body: some View {
        let account = auth.username.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if account.isEmpty {
            ContentUnavailableView("Sign in to save attendance plans", systemImage: "calendar")
        } else {
            AttendancePlanList(account: account).id(account)
        }
    }
}

private struct AttendancePlanList: View {
    @EnvironmentObject private var dataManager: DataManager
    @AppStorage(VTOPPersonalizationPreferences.attendanceThresholdKey) private var target = 75
    @AppStorage private var stored: Data

    init(account: String) {
        _stored = AppStorage(wrappedValue: Data(), "vtop_attendance_plans.\(account)")
    }

    private var plans: [AttendancePlan] {
        (try? JSONDecoder().decode([AttendancePlan].self, from: stored)) ?? []
    }

    var body: some View {
        List {
            Section("Create a plan") {
                if dataManager.attendance.isEmpty {
                    Text("Open Attendance and sync a semester to start from your course totals.")
                }
                ForEach(dataManager.attendance) { row in
                    let title = [row.courseCode, row.courseTitle, row.slot].compactMap { $0 }
                        .filter { !$0.isEmpty }.joined(separator: " · ")
                    Button {
                        let plan = AttendancePlan(name: title.isEmpty ? "Course \(row.courseId)" : title,
                                                  attended: row.attended, total: row.total,
                                                  target: min(max(target, 1), 100))
                        save(plans + [plan])
                    } label: {
                        LabeledContent(title.isEmpty ? "Course \(row.courseId)" : title,
                                       value: row.attendanceRatio)
                    }
                    .disabled(row.attended < 0 || row.total < row.attended || row.total > 10_000)
                    .accessibilityIdentifier("attendance-create-\(row.id)")
                }
            }
            Section("Saved plans") {
                ForEach(plans) { plan in
                    NavigationLink(plan.name) {
                        AttendancePlanDetail(plan: Binding {
                            plans.first { $0.id == plan.id } ?? plan
                        } set: { updated in
                            save(plans.map { $0.id == updated.id ? updated : $0 })
                        })
                    }
                    .accessibilityIdentifier("attendance-saved-plan")
                }
                .onDelete { offsets in
                    var updated = plans
                    updated.remove(atOffsets: offsets)
                    save(updated)
                }
            }
        }
        .listSectionSpacing(.compact)
        .navigationTitle("Attendance Planner")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func save(_ plans: [AttendancePlan]) {
        if let encoded = try? JSONEncoder().encode(plans) { stored = encoded }
    }
}

private struct AttendancePlanDetail: View {
    @Binding var plan: AttendancePlan

    var body: some View {
        List {
            Section {
                LabeledContent("Starting attendance", value: "\(plan.attended)/\(plan.total)")
                Stepper("Target \(plan.target)%", value: $plan.target, in: 1...100)
            } footer: {
                Text("Baseline copied into this plan on \(plan.capturedAt.formatted(date: .abbreviated, time: .omitted)). It stays fixed as you edit the plan.")
            }
            ForEach(Array(plan.weeks.enumerated()), id: \.element.id) { index, week in
                if let binding = weekBinding(week.id) {
                    Section("Week \(index + 1)") {
                        Stepper("Attend \(week.attend)", value: binding.attend, in: 0...100)
                        Stepper("Miss \(week.miss)", value: binding.miss, in: 0...100)
                        let projection = plan.projection(through: index + 1)
                        if let percentage = projection.percentage {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Projected attendance: \(percentage, specifier: "%.2f")%")
                                    .accessibilityIdentifier("attendance-projected-\(index)")
                                if let recovery = projection.recovery {
                                    Text(recovery == 0 ? "At or above target" : "Attend the next \(recovery) classes to reach your target.")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                } else {
                                    Text("100% cannot be recovered after an absence.")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        Button("Remove week", role: .destructive) {
                            plan.weeks.removeAll { $0.id == week.id }
                        }
                    }
                }
            }
            Button("Add week") { plan.weeks.append(.init()) }
                .disabled(plan.weeks.count >= 52)
        }
        .listSectionSpacing(.compact)
        .navigationTitle(plan.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func weekBinding(_ id: UUID) -> Binding<AttendancePlan.Week>? {
        guard let initial = plan.weeks.first(where: { $0.id == id }) else { return nil }
        return Binding {
            plan.weeks.first { $0.id == id } ?? initial
        } set: { updated in
            if let index = plan.weeks.firstIndex(where: { $0.id == id }) {
                plan.weeks[index] = updated
            }
        }
    }
}
