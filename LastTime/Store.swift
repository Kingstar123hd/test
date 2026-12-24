import Foundation
import SwiftData
import WidgetKit

/// One database shared by the app, Siri and notification buttons.
@MainActor
enum Store {
    static let container: ModelContainer = {
        do {
            // The list stays in the app's own folder; the widget gets a copy through WidgetFeed.
            let configuration = ModelConfiguration(groupContainer: .none)
            return try ModelContainer(for: TrackedItem.self, configurations: configuration)
        } catch {
            fatalError("Could not open the Last Time database: \(error)")
        }
    }()

    static func all() -> [TrackedItem] {
        (try? container.mainContext.fetch(FetchDescriptor<TrackedItem>())) ?? []
    }

    static func item(_ uid: UUID) -> TrackedItem? {
        all().first { $0.uid == uid }
    }

    /// Returns false when that day is already logged.
    @discardableResult
    static func markDone(_ item: TrackedItem, on date: Date = Date()) -> Bool {
        let alreadyLogged = item.log.contains { Calendar.current.isDate($0, inSameDayAs: date) }
        guard !alreadyLogged else { return false }
        item.log = (item.log + [date]).sorted(by: >)
        commit(item)
        return true
    }

    /// Saves the item and updates its reminder and the widget.
    static func commit(_ item: TrackedItem) {
        try? item.modelContext?.save()
        Reminders.sync(item)
        updateWidget()
    }

    #if DEBUG
    /// Fills an empty list with examples when launched with -demo, for screenshots.
    static func addDemoItems() {
        guard CommandLine.arguments.contains("-demo"), all().isEmpty else { return }
        for sample in FeedItem.samples {
            let log = [sample.last].compactMap { $0 }
            let item = TrackedItem(
                name: sample.name, everyDays: sample.everyDays, remind: false, log: log)
            container.mainContext.insert(item)
        }
        try? container.mainContext.save()
    }
    #endif

    static func updateWidget() {
        let feed = all().map {
            FeedItem(id: $0.uid, name: $0.name, everyDays: $0.everyDays, last: $0.log.first)
        }
        WidgetFeed.save(feed)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
