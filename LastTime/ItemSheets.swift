import SwiftUI

struct AddItemView: View {
    @Environment(\.dismiss) private var dismiss
    let onAdd: @MainActor (String, Int, Date, Bool) -> Void

    @State private var name: String
    @State private var everyDays: Int
    @State private var lastDone = Date()
    @State private var remind = true
    @FocusState private var nameFocused: Bool

    private let shortcuts: [RepeatChoice] = [
        RepeatChoice(days: 0, label: "Today"),
        RepeatChoice(days: 1, label: "Yesterday"),
        RepeatChoice(days: 7, label: "A week ago"),
        RepeatChoice(days: 30, label: "A month ago"),
        RepeatChoice(days: 90, label: "3 months ago")
    ]

    init(suggestion: Suggestion?, onAdd: @escaping @MainActor (String, Int, Date, Bool) -> Void) {
        self.onAdd = onAdd
        _name = State(initialValue: suggestion?.name ?? "")
        _everyDays = State(initialValue: suggestion?.everyDays ?? 30)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section("What is it?") {
                    TextField("Change the air filter", text: $name)
                        .focused($nameFocused)
                }
                Section("Last done") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(shortcuts) { shortcut in
                                Button(shortcut.label) { lastDone = daysAgo(shortcut.days) }
                                    .buttonStyle(.bordered)
                                    .buttonBorderShape(.capsule)
                            }
                        }
                    }
                    DatePicker("Date", selection: $lastDone, in: ...Date(), displayedComponents: .date)
                }
                Section {
                    RepeatPicker(days: $everyDays)
                    Toggle("Remind me when it's due", isOn: $remind)
                        .disabled(everyDays == 0)
                }
            }
            .navigationTitle("Track something")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        onAdd(trimmedName, min(max(everyDays, 0), 3650), lastDone, remind)
                        dismiss()
                    }
                    .disabled(trimmedName.isEmpty)
                }
            }
            .onAppear { nameFocused = name.isEmpty }
        }
    }

    private func daysAgo(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
    }
}

struct DetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var item: TrackedItem
    let onDelete: () -> Void

    @State private var pastDate = Date()

    private var alreadyLogged: Bool {
        item.log.contains { Calendar.current.isDate($0, inSameDayAs: pastDate) }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(item.entries) { entry in
                        HStack {
                            Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                            Spacer()
                            Text(entry.gap.map { DueStatus.count($0) + " later" } ?? "First entry")
                                .foregroundStyle(.secondary)
                        }
                        .deleteDisabled(item.log.count < 2)
                    }
                    .onDelete { item.log.remove(atOffsets: $0) }
                    HStack {
                        DatePicker("Another date", selection: $pastDate, in: ...Date(), displayedComponents: .date)
                        Button("Add") { item.log = (item.log + [pastDate]).sorted(by: >) }
                            .buttonStyle(.bordered)
                            .disabled(alreadyLogged)
                    }
                } header: {
                    Text("History")
                } footer: {
                    if let average = item.averageGap {
                        Text("You do this about every \(DueStatus.count(average)).")
                    }
                }
                Section {
                    TextField("Name", text: $item.name)
                    TextField("Note, such as a size or brand", text: $item.note, axis: .vertical)
                    RepeatPicker(days: $item.everyDays)
                    Toggle("Remind me when it's due", isOn: $item.remind)
                        .disabled(item.everyDays == 0)
                }
                Section {
                    Button("Delete this item", role: .destructive, action: onDelete)
                }
            }
            .navigationTitle(item.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct RepeatPicker: View {
    @Binding var days: Int
    @State private var isCustom: Bool

    init(days: Binding<Int>) {
        _days = days
        let current = days.wrappedValue
        _isCustom = State(initialValue: !RepeatChoice.presets.contains { $0.days == current })
    }

    private var choice: Binding<Int> {
        Binding(
            get: { isCustom ? -1 : days },
            set: { newValue in
                isCustom = newValue == -1
                if newValue >= 0 {
                    days = newValue
                } else if days == 0 {
                    days = 45
                }
            })
    }

    var body: some View {
        Picker("Do it again", selection: choice) {
            ForEach(RepeatChoice.presets) { preset in
                Text(preset.label).tag(preset.days)
            }
            Text("Custom").tag(-1)
        }
        if isCustom {
            Stepper(value: $days, in: 1...3650) {
                HStack {
                    Text("Every")
                    TextField("Days", value: $days, format: .number)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.center)
                        .frame(width: 64)
                    Text("days")
                }
            }
        }
    }
}
