import Foundation

struct StudentNote: Codable, Identifiable, Equatable {
    var id: UUID
    var title: String
    var body: String
    var linkedCourseId: Int?
    var createdAt: Date
    var updatedAt: Date
}

enum StudyTaskRepeat: String, Codable, CaseIterable {
    case daily = "Daily"
    case weekly = "Weekly"

    func nextDueDate(after dueDate: Date, completedAt: Date, calendar: Calendar = .current) -> Date? {
        let dueDay = calendar.startOfDay(for: dueDate)
        let today = calendar.startOfDay(for: completedAt)
        let interval = self == .daily ? 1 : 7
        let elapsed = max(0, calendar.dateComponents([.day], from: dueDay, to: today).day ?? 0)
        return calendar.date(byAdding: .day, value: (elapsed / interval + 1) * interval, to: dueDay)
    }
}

struct StudentTodo: Codable, Identifiable, Equatable {
    var id: UUID
    var title: String
    var isCompleted: Bool
    var dueDate: Date?
    var linkedCourseId: Int?
    var createdAt: Date
    var repeatRule: StudyTaskRepeat? = nil
    var reminderMinute: Int? = nil
}

final class NotesAndTodosStore: ObservableObject {
    @Published private(set) var notes: [StudentNote] = []
    @Published private(set) var todos: [StudentTodo] = []

    private let notesKey = "vtop_student_notes_v1"
    private let todosKey = "vtop_student_todos_v1"

    private var persistenceAllowed: Bool {
        AppCacheSettings.UserStore.isEnabled(.notesAndTodos)
    }
    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    init() {
        if persistenceAllowed {
            load()
        } else {
            notes = []
            todos = []
            UserDefaults.standard.removeObject(forKey: notesKey)
            UserDefaults.standard.removeObject(forKey: todosKey)
        }
    }

    func addNote(title: String, body: String, linkedCourseId: Int?) {
        let now = Date()
        let note = StudentNote(
            id: UUID(),
            title: title,
            body: body,
            linkedCourseId: linkedCourseId,
            createdAt: now,
            updatedAt: now
        )
        notes.insert(note, at: 0)
        persistNotes()
    }

    func updateNote(_ note: StudentNote) {
        guard let i = notes.firstIndex(where: { $0.id == note.id }) else { return }
        var n = note
        n.updatedAt = Date()
        notes[i] = n
        persistNotes()
    }

    func deleteNotes(at offsets: IndexSet) {
        notes.remove(atOffsets: offsets)
        persistNotes()
    }

    func addTodo(title: String, dueDate: Date?, linkedCourseId: Int?, repeatRule: StudyTaskRepeat? = nil,
                 reminderMinute: Int? = nil) {
        let item = StudentTodo(
            id: UUID(),
            title: title,
            isCompleted: false,
            dueDate: dueDate,
            linkedCourseId: linkedCourseId,
            createdAt: Date(),
            repeatRule: dueDate == nil ? nil : repeatRule,
            reminderMinute: dueDate == nil ? nil : reminderMinute
        )
        todos.insert(item, at: 0)
        if persistenceAllowed { StudyTaskReminder.update(item) }
        persistTodos()
    }

    func toggleTodo(_ id: UUID) {
        guard let i = todos.firstIndex(where: { $0.id == id }) else { return }
        if !todos[i].isCompleted, let rule = todos[i].repeatRule, let due = todos[i].dueDate,
           let next = rule.nextDueDate(after: due, completedAt: .now) {
            todos[i].dueDate = next
        } else {
            todos[i].isCompleted.toggle()
        }
        if persistenceAllowed { StudyTaskReminder.update(todos[i]) }
        persistTodos()
    }

    func updateTodo(_ todo: StudentTodo) {
        guard let i = todos.firstIndex(where: { $0.id == todo.id }) else { return }
        todos[i] = todo
        if persistenceAllowed { StudyTaskReminder.update(todo) }
        persistTodos()
    }

    func deleteTodos(at offsets: IndexSet) {
        StudyTaskReminder.cancel(offsets.map { todos[$0].id })
        todos.remove(atOffsets: offsets)
        persistTodos()
    }

    /// Call after the user changes the “save notes & to-dos” toggle in Cache management.
    func applyCacheSettingsPreference() {
        if persistenceAllowed {
            load()
        } else {
            clearAll()
        }
    }

    func clearAll() {
        StudyTaskReminder.cancel(todos.map(\.id))
        notes = []
        todos = []
        UserDefaults.standard.removeObject(forKey: notesKey)
        UserDefaults.standard.removeObject(forKey: todosKey)
    }

    private func load() {
        guard persistenceAllowed else { return }
        if let data = UserDefaults.standard.data(forKey: notesKey),
           let decoded = try? decoder.decode([StudentNote].self, from: data) {
            notes = decoded
        }
        if let data = UserDefaults.standard.data(forKey: todosKey),
           let decoded = try? decoder.decode([StudentTodo].self, from: data) {
            todos = decoded
        }
    }

    private func persistNotes() {
        guard persistenceAllowed else { return }
        guard let data = try? encoder.encode(notes) else { return }
        UserDefaults.standard.set(data, forKey: notesKey)
    }

    private func persistTodos() {
        guard persistenceAllowed else { return }
        guard let data = try? encoder.encode(todos) else { return }
        UserDefaults.standard.set(data, forKey: todosKey)
    }
}
