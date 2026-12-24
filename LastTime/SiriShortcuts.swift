import AppIntents
import Foundation

struct ItemEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Item"
    static var defaultQuery = ItemQuery()

    let id: UUID
    let name: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }
}

struct ItemQuery: EntityStringQuery {
    @MainActor
    func entities(for identifiers: [UUID]) async throws -> [ItemEntity] {
        Store.all().filter { identifiers.contains($0.uid) }.map { ItemEntity(id: $0.uid, name: $0.name) }
    }

    @MainActor
    func entities(matching string: String) async throws -> [ItemEntity] {
        Store.all().filter { $0.name.localizedCaseInsensitiveContains(string) }
            .map { ItemEntity(id: $0.uid, name: $0.name) }
    }

    @MainActor
    func suggestedEntities() async throws -> [ItemEntity] {
        Store.all().map { ItemEntity(id: $0.uid, name: $0.name) }
    }
}

struct LogItemIntent: AppIntent {
    static var title: LocalizedStringResource = "Log It for Today"
    static var description = IntentDescription("Records that you did something today.")

    @Parameter(title: "Item")
    var item: ItemEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Log \(\.$item) for today")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let found = Store.item(item.id) else {
            return .result(dialog: "I couldn't find that in Last Time.")
        }
        let added = Store.markDone(found)
        let message = added ? "Logged \(found.name) for today." : "\(found.name) is already logged today."
        return .result(dialog: "\(message)")
    }
}

struct CheckItemIntent: AppIntent {
    static var title: LocalizedStringResource = "When Did I Last Do It?"
    static var description = IntentDescription("Tells you how long it has been.")

    @Parameter(title: "Item")
    var item: ItemEntity

    static var parameterSummary: some ParameterSummary {
        Summary("When did I last do \(\.$item)?")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let found = Store.item(item.id), let since = found.status(now: Date()).daysSince else {
            return .result(dialog: "I couldn't find that in Last Time.")
        }
        let when = since == 0 ? "today" : "\(DueStatus.count(since)) ago"
        let message = "\(found.name): \(when)."
        return .result(dialog: "\(message)")
    }
}

struct LastTimeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogItemIntent(),
            phrases: [
                "Log \(\.$item) in \(.applicationName)",
                "Log something in \(.applicationName)"
            ],
            shortTitle: "Log it for today",
            systemImageName: "checkmark.circle")
        AppShortcut(
            intent: CheckItemIntent(),
            phrases: [
                "When did I \(\.$item) in \(.applicationName)",
                "Check something in \(.applicationName)"
            ],
            shortTitle: "When did I last do it?",
            systemImageName: "calendar")
    }
}
