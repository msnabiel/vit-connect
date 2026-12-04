import SwiftUI

private struct FFCSDraft: Codable, Identifiable {
    struct CourseChoice: Codable, Identifiable {
        var id = UUID()
        var code = ""
        var slots = ""
        var tokens: Set<String> {
            Set(slots.uppercased().split { $0.isWhitespace || $0 == "+" || $0 == "," }.map(String.init))
        }
        var normalizedCode: String { code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() }
    }

    var id = UUID()
    var title: String
    var choices = [CourseChoice()]
    var selectedSlots: Set<String> { choices.reduce(into: []) { $0.formUnion($1.tokens) } }

    func unverifiedSlots(in grid: [TimetableSlot]) -> [String] {
        let covered = Set(grid.flatMap { row -> [String] in
            guard let start = Self.minutes(row.startTime), let end = Self.minutes(row.endTime),
                  start < end else { return [] }
            return (0..<7).compactMap { row.slotCode(on: $0)?.uppercased() }
        })
        return selectedSlots.subtracting(covered).sorted()
    }

    func clashes(in grid: [TimetableSlot]) -> [String] {
        let periods = choices.map { choice in
            grid.flatMap { row -> [(day: Int, start: Int, end: Int)] in
                guard let start = Self.minutes(row.startTime), let end = Self.minutes(row.endTime),
                      start < end else { return [] }
                return (0..<7).compactMap { day in
                    guard let token = row.slotCode(on: day)?.uppercased(), choice.tokens.contains(token) else { return nil }
                    return (day, start, end)
                }
            }
        }
        return choices.indices.flatMap { first in
            choices.indices.dropFirst(first + 1).compactMap { second -> String? in
                let shared = choices[first].tokens.intersection(choices[second].tokens)
                let overlaps = periods[first].contains { a in
                    periods[second].contains { b in a.day == b.day && a.start < b.end && b.start < a.end }
                }
                guard overlaps || !shared.isEmpty else { return nil }
                let a = choices[first].normalizedCode
                let b = choices[second].normalizedCode
                let detail = shared.isEmpty ? "overlapping times" : shared.sorted().joined(separator: ", ")
                return "\(a.isEmpty ? "Course \(first + 1)" : a) and \(b.isEmpty ? "Course \(second + 1)" : b): \(detail)"
            }
        }
    }

    func sharedChoices(with other: Self) -> [String] {
        Set(choices.compactMap { choice -> String? in
            guard !choice.normalizedCode.isEmpty, !choice.tokens.isEmpty,
                  other.choices.contains(where: {
                      $0.normalizedCode == choice.normalizedCode && $0.tokens == choice.tokens
                  }) else { return nil }
            return "\(choice.normalizedCode) · \(choice.tokens.sorted().joined(separator: "+"))"
        }).sorted()
    }

    private static func minutes(_ time: String) -> Int? {
        let parts = time.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, let hour = Int(parts[0]), let minute = Int(parts[1]),
              (0..<24).contains(hour), (0..<60).contains(minute) else { return nil }
        return hour * 60 + minute
    }
}

struct FFCSPlannerView: View {
    @EnvironmentObject private var auth: AuthenticationViewModel

    var body: some View {
        let account = auth.username.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if account.isEmpty {
            ContentUnavailableView("Sign in to save FFCS drafts", systemImage: "calendar.badge.plus")
        } else {
            FFCSDraftList(account: account).id(account)
        }
    }
}

private struct FFCSDraftList: View {
    @AppStorage private var data: Data
    @State private var title = ""
    @State private var sharedDraft = ""
    @State private var invalidImport = false

    init(account: String) {
        _data = AppStorage(wrappedValue: Data(), "vtop_ffcs_drafts.\(account)")
    }

    private var drafts: [FFCSDraft] {
        (try? JSONDecoder().decode([FFCSDraft].self, from: data)) ?? []
    }

    var body: some View {
        List {
            Section("New draft") {
                TextField("Draft name", text: $title)
                Button("Create draft") {
                    save(drafts + [FFCSDraft(title: title.trimmingCharacters(in: .whitespacesAndNewlines))])
                    title = ""
                }
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            Section("Saved drafts") {
                ForEach(drafts) { draft in
                    NavigationLink(draft.title) {
                        FFCSDraftEditor(draft: Binding {
                            drafts.first { $0.id == draft.id } ?? draft
                        } set: { updated in
                            save(drafts.map { $0.id == updated.id ? updated : $0 })
                        }, otherDrafts: drafts.filter { $0.id != draft.id })
                    }
                }
                .onDelete { offsets in
                    var updated = drafts
                    updated.remove(atOffsets: offsets)
                    save(updated)
                }
            }
            Section("Import a shared draft") {
                TextField("Paste FFCS draft text", text: $sharedDraft, axis: .vertical)
                Button("Import draft") { importDraft() }
                    .disabled(sharedDraft.isEmpty)
            }
        }
        .listSectionSpacing(.compact)
        .navigationTitle("FFCS Planner")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Couldn’t import draft", isPresented: $invalidImport) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Paste the full text exported by VIT Connect’s FFCS Planner.")
        }
    }

    private func importDraft() {
        let input = sharedDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard input.hasPrefix("VIT-FFCS-1\n"), input.utf8.count <= 65_536,
              let draft = try? JSONDecoder().decode(FFCSDraft.self, from: Data(input.dropFirst(11).utf8)),
              !draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              draft.choices.count <= 50 else {
            invalidImport = true
            return
        }
        save(drafts + [FFCSDraft(title: draft.title, choices: draft.choices.map {
            FFCSDraft.CourseChoice(code: $0.code, slots: $0.slots)
        })])
        sharedDraft = ""
    }

    private func save(_ drafts: [FFCSDraft]) {
        if let encoded = try? JSONEncoder().encode(drafts) { data = encoded }
    }
}

private struct FFCSDraftEditor: View {
    @EnvironmentObject private var dataManager: DataManager
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Binding var draft: FFCSDraft
    let otherDrafts: [FFCSDraft]
    @State private var comparison: UUID?

    var body: some View {
        List {
            Section("Course choices") {
                ForEach($draft.choices) { $choice in
                    let layout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                        : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
                    layout {
                        TextField("Course code", text: $choice.code)
                        TextField("Slots", text: $choice.slots, prompt: Text("Slots (A1 + L15)"))
                            .accessibilityIdentifier("ffcs-slot-field")
                    }
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                }
                .onDelete { draft.choices.remove(atOffsets: $0) }
                Button("Add course") { draft.choices.append(.init()) }
                    .disabled(draft.choices.count >= 50)
            }
            Section {
                let clashes = draft.clashes(in: dataManager.timetable)
                let unverified = draft.unverifiedSlots(in: dataManager.timetable)
                if draft.selectedSlots.isEmpty {
                    Text("Enter slots to check your draft.")
                } else if clashes.isEmpty {
                    Text(unverified.isEmpty ? "No clashes detected" : "No clashes found in the slots that could be checked.")
                }
                ForEach(clashes.indices, id: \.self) { Text(clashes[$0]) }
                if !unverified.isEmpty {
                    Label("Missing from the loaded grid: \(unverified.joined(separator: ", "))",
                          systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                }
            } header: {
                Text("Clash check")
            } footer: {
                Text("Confirm against the registration grid for your term.")
            }
            if !otherDrafts.isEmpty {
                Section("Compare drafts") {
                    Picker("Compare with", selection: $comparison) {
                        Text("Choose a draft").tag(nil as UUID?)
                        ForEach(otherDrafts) { Text($0.title).tag(Optional($0.id)) }
                    }
                    if let other = otherDrafts.first(where: { $0.id == comparison }) {
                        let shared = draft.sharedChoices(with: other)
                        if shared.isEmpty { Text("No identical course and slot choices.") }
                        ForEach(shared, id: \.self) { Text($0) }
                    }
                }
            }
            if let json = try? JSONEncoder().encode(draft) {
                ShareLink(item: "VIT-FFCS-1\n" + String(decoding: json, as: UTF8.self)) {
                    Label("Share draft text", systemImage: "square.and.arrow.up")
                }
            }
        }
        .listSectionSpacing(.compact)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(draft.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
