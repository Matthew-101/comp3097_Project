import SwiftUI

@main
struct NotesApp: App {
    var body: some Scene {
        WindowGroup {
            NotesListView()
        }
    }
}

struct NotesListView: View {
    var body: some View {
        NavigationStack {
            List {
                NavigationLink("Buy groceries", destination: EditNoteView(title: "Buy groceries", bodyText: ""))
                NavigationLink("Call Mom", destination: EditNoteView(title: "Call Mom", bodyText: ""))
            }
            .navigationTitle("Notes")
            .toolbar {
                NavigationLink(destination: AddNoteView()) {
                    Image(systemName: "plus")
                }
            }
        }
    }
}

struct AddNoteView: View {
    @State private var title = ""
    @State private var bodyText = ""
    @State private var dueDate = Date()
    @State private var hasDueDate = false

    var body: some View {
        Form {
            Section("Note") {
                TextField("Title", text: $title)
                TextEditor(text: $bodyText)
                    .frame(height: 100)
            }

            Section("Due Date") {
                Toggle("Set Due Date", isOn: $hasDueDate)
                if hasDueDate {
                    DatePicker("Select Date & Time", selection: $dueDate)
                        .datePickerStyle(.compact)
                }
            }
        }
        .navigationTitle("Add Note")
        .toolbar {
            Button("Save") {
                // Add save function
                print("Title: \(title), Due: \(hasDueDate ? "\(dueDate)" : "None")")
            }
        }
    }
}

struct EditNoteView: View {
    @State var title: String
    @State var bodyText: String
    @State var dueDate: Date
    @State var hasDueDate: Bool

    init(title: String, bodyText: String, dueDate: Date? = nil) {
        _title = State(initialValue: title)
        _bodyText = State(initialValue: bodyText)
        
        if let date = dueDate {
            _dueDate = State(initialValue: date)
            _hasDueDate = State(initialValue: true)
        } else {
            _dueDate = State(initialValue: Date())
            _hasDueDate = State(initialValue: false)
        }
    }

    var body: some View {
        Form {
            Section("Note") {
                TextField("Title", text: $title)
                TextEditor(text: $bodyText)
                    .frame(height: 100)
            }

            Section("Due Date") {
                Toggle("Set Due Date", isOn: $hasDueDate)
                if hasDueDate {
                    DatePicker("Select Date & Time", selection: $dueDate)
                        .datePickerStyle(.compact)
                }
            }
        }
        .navigationTitle("Edit Note")
        .toolbar {
            Button("Save") {
                // Add save function
                print("Title: \(title), Due: \(hasDueDate ? "\(dueDate)" : "None")")
            }
        }
    }
}
