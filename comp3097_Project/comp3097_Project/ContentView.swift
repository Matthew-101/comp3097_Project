import SwiftUI
import UserNotifications

struct NoteItem: Identifiable, Codable {
    var id = UUID()
    var title: String
    var body: String
    var dueDate: Date?
    var priority: String
    var isCompleted: Bool
}

@main
struct SimpleNotesApp: App {

    init() {
        requestNotificationPermission()
    }

    var body: some Scene {
        WindowGroup {
            NotesListView()
        }
    }
}

struct NotesListView: View {

    @State private var notes: [NoteItem] = []

    var body: some View {

        NavigationStack {

            List {

                ForEach(notes) { note in

                    NavigationLink(
                        destination: EditNoteView(note: note, notes: $notes)
                    ) {

                        HStack {

                            Circle()
                                .fill(priorityColor(note.priority))
                                .frame(width: 10, height: 10)

                            VStack(alignment: .leading) {

                                Text(note.title)
                                    .font(.headline)

                                if let due = note.dueDate {
                                    Text("Due: \(due.formatted())")
                                        .font(.subheadline)
                                }
                            }
                        }
                    }
                }
                .onDelete(perform: deleteNote)
            }

            .navigationTitle("Tasks")

            .toolbar {

                NavigationLink(destination: AddNoteView(notes: $notes)) {

                    Image(systemName: "plus")
                }
            }

            .onAppear {
                loadNotes()
            }
        }
    }

    func deleteNote(at offsets: IndexSet) {

        for index in offsets {

            let note = notes[index]

            cancelNotification(id: note.id)
        }

        notes.remove(atOffsets: offsets)

        saveNotes()
    }

    func priorityColor(_ p: String) -> Color {

        switch p {
        case "high": return .red
        case "low": return .green
        default: return .yellow
        }
    }

    func saveNotes() {

        if let encoded = try? JSONEncoder().encode(notes) {

            UserDefaults.standard.set(encoded, forKey: "notes")
        }
    }

    func loadNotes() {

        if let data = UserDefaults.standard.data(forKey: "notes"),
           let decoded = try? JSONDecoder().decode([NoteItem].self, from: data) {

            notes = decoded
        }
    }
}

struct AddNoteView: View {

    @Binding var notes: [NoteItem]

    @Environment(\.dismiss) var dismiss

    @State private var title = ""
    @State private var noteBody = ""
    @State private var hasDueDate = false
    @State private var dueDate = Date()
    @State private var notify = false
    @State private var priority = "normal"

    var body: some View {

        Form {

            Section("Task") {

                TextField("Title", text: $title)

                TextEditor(text: $noteBody)
                    .frame(height: 100)
            }

            Section("Due Date") {

                Toggle("Add Due Date", isOn: $hasDueDate)

                if hasDueDate {

                    DatePicker(
                        "Date",
                        selection: $dueDate
                    )

                    Toggle("Enable Notification", isOn: $notify)
                }
            }

            Section("Priority") {

                Picker("Priority", selection: $priority) {

                    Text("Low").tag("low")
                    Text("Normal").tag("normal")
                    Text("High").tag("high")
                }
                .pickerStyle(.segmented)
            }
        }

        .navigationTitle("Add Task")

        .toolbar {

            Button("Save") {

                let newNote = NoteItem(
                    title: title,
                    body: noteBody,
                    dueDate: hasDueDate ? dueDate : nil,
                    priority: priority,
                    isCompleted: false
                )

                notes.append(newNote)

                saveNotes()

                if hasDueDate && notify {

                    scheduleNotification(
                        id: newNote.id,
                        title: title,
                        body: noteBody,
                        date: dueDate
                    )
                }

                dismiss()
            }
        }
    }

    func saveNotes() {

        if let encoded = try? JSONEncoder().encode(notes) {

            UserDefaults.standard.set(encoded, forKey: "notes")
        }
    }
}

struct EditNoteView: View {

    var note: NoteItem
    @Binding var notes: [NoteItem]

    @Environment(\.dismiss) var dismiss

    @State private var title: String
    @State private var noteBody: String
    @State private var hasDueDate: Bool
    @State private var dueDate: Date
    @State private var notify = false
    @State private var priority: String

    init(note: NoteItem, notes: Binding<[NoteItem]>) {

        self.note = note
        self._notes = notes

        _title = State(initialValue: note.title)
        _noteBody = State(initialValue: note.body)

        if let d = note.dueDate {
            _dueDate = State(initialValue: d)
            _hasDueDate = State(initialValue: true)
        } else {
            _dueDate = State(initialValue: Date())
            _hasDueDate = State(initialValue: false)
        }

        _priority = State(initialValue: note.priority)
    }

    var body: some View {

        Form {

            Section("Task") {

                TextField("Title", text: $title)

                TextEditor(text: $noteBody)
                    .frame(height: 100)
            }

            Section("Due Date") {

                Toggle("Add Due Date", isOn: $hasDueDate)

                if hasDueDate {

                    DatePicker("Date", selection: $dueDate)

                    Toggle("Enable Notification", isOn: $notify)
                }
            }

            Section("Priority") {

                Picker("Priority", selection: $priority) {

                    Text("Low").tag("low")
                    Text("Normal").tag("normal")
                    Text("High").tag("high")
                }
                .pickerStyle(.segmented)
            }

            Section {

                Button(role: .destructive) {

                    deleteTask()

                } label: {

                    Text("Delete Task")
                }
            }
        }

        .navigationTitle("Edit Task")

        .toolbar {

            Button("Save") {

                saveChanges()

                dismiss()
            }
        }
    }

    func saveChanges() {

        if let index = notes.firstIndex(where: { $0.id == note.id }) {

            notes[index].title = title
            notes[index].body = noteBody
            notes[index].priority = priority
            notes[index].dueDate = hasDueDate ? dueDate : nil
        }

        saveNotes()

        if hasDueDate && notify {

            scheduleNotification(
                id: note.id,
                title: title,
                body: noteBody,
                date: dueDate
            )
        }
    }

    func deleteTask() {

        cancelNotification(id: note.id)

        notes.removeAll { $0.id == note.id }

        saveNotes()

        dismiss()
    }

    func saveNotes() {

        if let encoded = try? JSONEncoder().encode(notes) {

            UserDefaults.standard.set(encoded, forKey: "notes")
        }
    }
}

func requestNotificationPermission() {
    UNUserNotificationCenter.current().requestAuthorization(
        options: [.alert, .sound, .badge]
    ) { granted, error in
        if granted {
            print("Notifications allowed")
        } else {
            print("Notifications denied")
        }
    }
}

func scheduleNotification(id: UUID, title: String, body: String, date: Date) {

    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    content.sound = .default

    let trigger = UNCalendarNotificationTrigger(
        dateMatching: Calendar.current.dateComponents(
            [.year,.month,.day,.hour,.minute],
            from: date
        ),
        repeats: false
    )

    let request = UNNotificationRequest(
        identifier: id.uuidString,
        content: content,
        trigger: trigger
    )

    UNUserNotificationCenter.current().add(request)
}

func cancelNotification(id: UUID) {

    UNUserNotificationCenter.current()
        .removePendingNotificationRequests(
            withIdentifiers: [id.uuidString]
        )
}
