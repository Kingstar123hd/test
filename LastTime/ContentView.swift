import AppIntents
import Combine
import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var items: [TrackedItem]

    @State private var now = Date()
    @State private var adding: AddRequest?
    @State private var selected: TrackedItem?
    @State private var lastOpened: TrackedItem?
    @State private var deleteOnDismiss = false
    @State private var toast: Toast?
    @State private var logCount = 0

    private let dayChanged = NotificationCenter.default
        .publisher(for: .NSCalendarDayChanged)
        .receive(on: RunLoop.main)

    private var sorted: [TrackedItem] {
        items.sorted { first, second in
            let a = first.status(now: now).rank
            let b = second.status(now: now).rank
            if a != b { return a > b }
            return first.name.localizedStandardCompare(second.name) == .orderedAscending
        }
    }

    private var summary: String {
        let left = items.compactMap { $0.status(now: now).daysLeft }
        let due = left.filter { $0 <= 0 }.count
        let week = left.filter { $0 > 0 && $0 <= 7 }.count
        var parts: [String] = []
        if due > 0 { parts.append("\(due) due now") }
        if week > 0 { parts.append("\(week) due this week") }
        return parts.isEmpty ? "Nothing due this week" : parts.joined(separator: ", ")
    }

    var body: some View {
        NavigationStack {
            Group {
                if items.isEmpty {
                    StarterList { adding = AddRequest(suggestion: $0) }
                } else {
                    itemList
                }
            }
            .background(Color.ground)
            .navigationTitle("Last Time")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add", systemImage: "plus") { adding = AddRequest(suggestion: nil) }
                }
            }
        }
        .overlay(alignment: .bottom) { toastView }
        .sheet(item: $adding) { request in
            AddItemView(suggestion: request.suggestion, onAdd: add)
                .fontDesign(.rounded)
        }
        .sheet(item: $selected, onDismiss: finishEditing) { item in
            DetailView(item: item) {
                deleteOnDismiss = true
                selected = nil
            }
            .fontDesign(.rounded)
        }
        .sensoryFeedback(.success, trigger: logCount)
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            now = Date()
            Store.updateWidget()
        }
        .onReceive(dayChanged) { _ in now = Date() }
    }

    private var itemList: some View {
        List {
            Text(summary)
                .foregroundStyle(Color.softInk)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            ForEach(sorted) { item in
                ItemRow(
                    name: item.name,
                    note: item.note,
                    status: item.status(now: now),
                    onOpen: { open(item) },
                    onDone: { markDone(item) })
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 3, trailing: 0))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .swipeActions {
                    Button("Delete", systemImage: "trash", role: .destructive) { delete(item) }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .contentMargins(.bottom, 80, for: .scrollContent)
    }

    @ViewBuilder
    private var toastView: some View {
        if let toast {
            HStack(spacing: 16) {
                Text(toast.message).lineLimit(1)
                if let undo = toast.undo {
                    Button("Undo") {
                        withAnimation(.snappy) {
                            undo()
                            self.toast = nil
                        }
                    }
                    .fontWeight(.heavy)
                }
            }
            .foregroundStyle(Color.ground)
            .tint(Color.ground)
            .padding(.horizontal, 22)
            .frame(minHeight: 52)
            .background(Color.ink, in: Capsule())
            .padding(.bottom, 16)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .task(id: toast.id) {
                try? await Task.sleep(for: .seconds(5))
                if !Task.isCancelled { withAnimation { self.toast = nil } }
            }
        }
    }

    // MARK: - Actions

    private func add(name: String, everyDays: Int, lastDone: Date, remind: Bool) {
        let item = TrackedItem(name: name, everyDays: everyDays, remind: remind, log: [lastDone])
        withAnimation(.snappy) { context.insert(item) }
        Store.commit(item)
        LastTimeShortcuts.updateAppShortcutParameters()
    }

    private func markDone(_ item: TrackedItem) {
        let before = item.log
        now = Date()
        withAnimation(.snappy) {
            if Store.markDone(item) {
                logCount += 1
                toast = Toast(message: "Logged for today") {
                    item.log = before
                    Store.commit(item)
                }
            } else {
                toast = Toast(message: "Already logged today", undo: nil)
            }
        }
    }

    private func delete(_ item: TrackedItem) {
        let uid = item.uid, name = item.name, everyDays = item.everyDays
        let remind = item.remind, log = item.log, note = item.note
        Reminders.cancel(uid)
        withAnimation(.snappy) {
            context.delete(item)
            try? context.save()
            toast = Toast(message: "Deleted") {
                let copy = TrackedItem(
                    name: name, everyDays: everyDays, remind: remind, log: log, note: note, uid: uid)
                context.insert(copy)
                Store.commit(copy)
            }
        }
        Store.updateWidget()
        LastTimeShortcuts.updateAppShortcutParameters()
    }

    private func open(_ item: TrackedItem) {
        lastOpened = item
        deleteOnDismiss = false
        selected = item
    }

    private func finishEditing() {
        guard let item = lastOpened else { return }
        lastOpened = nil
        if deleteOnDismiss {
            deleteOnDismiss = false
            delete(item)
            return
        }
        let trimmed = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
        item.name = trimmed.isEmpty ? "Untitled" : trimmed
        item.everyDays = min(max(item.everyDays, 0), 3650)
        Store.commit(item)
        LastTimeShortcuts.updateAppShortcutParameters()
    }
}

struct AddRequest: Identifiable {
    let id = UUID()
    let suggestion: Suggestion?
}

struct Toast: Identifiable {
    let id = UUID()
    let message: String
    let undo: (() -> Void)?
}

/// First launch: pick something common, or write your own.
struct StarterList: View {
    let onPick: (Suggestion?) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 3) {
                Text("When did you last…")
                    .font(.title.weight(.heavy))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                ForEach(Suggestion.all) { suggestion in
                    Button { onPick(suggestion) } label: {
                        HStack {
                            Text(suggestion.name + "?")
                                .font(.title3.weight(.bold))
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 12)
                            Text(RepeatChoice.label(for: suggestion.everyDays))
                                .font(.subheadline)
                                .foregroundStyle(Color.softInk)
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 62)
                        .background(Color.track)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                Button("Something else") { onPick(nil) }
                    .font(.body.weight(.bold))
                    .foregroundStyle(Color.ground)
                    .padding(.horizontal, 24)
                    .frame(minHeight: 50)
                    .background(Color.ink, in: Capsule())
                    .padding(18)
            }
            .foregroundStyle(Color.ink)
        }
    }
}

#Preview {
    ContentView()
        .fontDesign(.rounded)
        .modelContainer(for: TrackedItem.self, inMemory: true)
}
