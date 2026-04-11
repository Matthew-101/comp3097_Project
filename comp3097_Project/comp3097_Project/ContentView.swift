import SwiftUI
import UserNotifications

struct NoteItem: Identifiable, Codable {
    var id = UUID()
    var title: String
    var body: String
    var dueDate: Date?
    var priority: String
    var isCompleted: Bool
    var notificationOption: String?
}

@main
struct SimpleNotesApp: App {
    init() { requestNotificationPermission() }
    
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
                    NavigationLink(destination: EditNoteView(note: note, notes: $notes)) {
                        HStack {
                            Circle()
                                .fill(priorityColor(note.priority))
                                .frame(width: 10, height: 10)
                            
                            VStack(alignment: .leading) {
                                HStack {
                                    Text(note.title)
                                        .font(.headline)
                                        .foregroundColor(note.isCompleted ? .gray : .primary)
                                        .strikethrough(note.isCompleted)
                                    
                                    if note.isCompleted {
                                        Spacer()
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.green)
                                    }
                                }
                                
                                if let due = note.dueDate {
                                    Text("Due: \(due.formatted())")
                                        .font(.subheadline)
                                        .foregroundColor(note.isCompleted ? .gray : .secondary)
                                }
                            }
                        }
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            toggleCompleted(note: note)
                        } label: {
                            Label(note.isCompleted ? "Mark Incomplete" : "Mark Complete", systemImage: note.isCompleted ? "xmark.circle" : "checkmark.circle")
                        }
                        .tint(note.isCompleted ? .orange : .green)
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
            .onAppear { loadNotes() }
        }
    }
    
    func toggleCompleted(note: NoteItem) {
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            notes[index].isCompleted.toggle()
            saveNotes()
        }
    }
    
    func deleteNote(at offsets: IndexSet) {
        for index in offsets { cancelNotification(id: notes[index].id) }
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
    @State private var notificationOption = "On Due Date"
    @State private var isCompleted = false
    
    let notificationOptions = [
        "On Due Date",
        "1 day before",
        "2 days before",
        "3 days before",
        "1 week before",
        "Daily until due"
    ]
    
    var body: some View {
        Form {
            Section("Task") {
                TextField("Title", text: $title)
                TextEditor(text: $noteBody).frame(height: 100)
                Toggle("Completed", isOn: $isCompleted)
            }
            
            Section("Due Date") {
                Toggle("Add Due Date", isOn: $hasDueDate)
                if hasDueDate {
                    DatePicker("Date", selection: $dueDate)
                    Toggle("Enable Notification", isOn: $notify)
                    if notify {
                        Picker("Notify me", selection: $notificationOption) {
                            ForEach(notificationOptions, id: \.self) { Text($0) }
                        }
                        .pickerStyle(.menu)
                    }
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
                    isCompleted: isCompleted,
                    notificationOption: notify ? notificationOption : nil
                )
                notes.append(newNote)
                saveNotes()
                
                if hasDueDate && notify, let option = newNote.notificationOption {
                    scheduleNotification(
                        id: newNote.id,
                        title: title,
                        body: noteBody,
                        dueDate: dueDate,
                        option: option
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
    @State private var notificationOption: String
    @State private var isCompleted: Bool
    
    let notificationOptions = [
        "On Due Date",
        "1 day before",
        "2 days before",
        "3 days before",
        "1 week before",
        "Daily until due"
    ]
    
    init(note: NoteItem, notes: Binding<[NoteItem]>) {
        self.note = note
        self._notes = notes
        
        _title = State(initialValue: note.title)
        _noteBody = State(initialValue: note.body)
        _hasDueDate = State(initialValue: note.dueDate != nil)
        _dueDate = State(initialValue: note.dueDate ?? Date())
        _priority = State(initialValue: note.priority)
        _notify = State(initialValue: note.notificationOption != nil)
        _notificationOption = State(initialValue: note.notificationOption ?? "On Due Date")
        _isCompleted = State(initialValue: note.isCompleted)
    }
    
    var body: some View {
        Form {
            Section("Task") {
                TextField("Title", text: $title)
                TextEditor(text: $noteBody).frame(height: 100)
                Toggle("Completed", isOn: $isCompleted)
            }
            
            Section("Due Date") {
                Toggle("Add Due Date", isOn: $hasDueDate)
                if hasDueDate {
                    DatePicker("Date", selection: $dueDate)
                    Toggle("Enable Notification", isOn: $notify)
                    if notify {
                        Picker("Notify me", selection: $notificationOption) {
                            ForEach(notificationOptions, id: \.self) { Text($0) }
                        }
                        .pickerStyle(.menu)
                    }
                }
            }
            
            Section("Priority") {
                Picker("Priority", selection: $priority) {
                    Text("Low").tag("low")
                    Text("Normal").tag("normal")
                    Text("High").tag("high")
                }.pickerStyle(.segmented)
            }
            
            Section {
                Button(role: .destructive) { deleteTask() } label: { Text("Delete Task") }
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
            notes[index].notificationOption = notify ? notificationOption : nil
            notes[index].isCompleted = isCompleted
        }
        
        saveNotes()
        cancelNotification(id: note.id)
        
        if hasDueDate && notify, let option = notes.first(where: { $0.id == note.id })?.notificationOption {
            scheduleNotification(
                id: note.id,
                title: title,
                body: noteBody,
                dueDate: dueDate,
                option: option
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
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
}

func scheduleNotification(id: UUID, title: String, body: String, dueDate: Date, option: String) {
    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    content.sound = .default
    
    let triggerDate = Calendar.current.date(byAdding: .day, value: optionDays(option: option), to: dueDate) ?? dueDate
    let trigger = UNCalendarNotificationTrigger(
        dateMatching: Calendar.current.dateComponents([.year,.month,.day,.hour,.minute], from: triggerDate),
        repeats: option == "Daily until due"
    )
    
    let request = UNNotificationRequest(identifier: id.uuidString, content: content, trigger: trigger)
    UNUserNotificationCenter.current().add(request)
}

func cancelNotification(id: UUID) {
    UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.uuidString])
}

func optionDays(option: String) -> Int {
    switch option {
    case "1 day before": return -1
    case "2 days before": return -2
    case "3 days before": return -3
    case "1 week before": return -7
    default: return 0
    }
}
