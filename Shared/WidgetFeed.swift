import Foundation

/// The little the widget needs to know about each item.
struct FeedItem: Codable, Identifiable {
    let id: UUID
    let name: String
    let everyDays: Int
    let last: Date?

    func status(now: Date) -> DueStatus {
        DueStatus(last: last, everyDays: everyDays, now: now)
    }

    static func sample(_ name: String, every: Int, daysAgo: Int) -> FeedItem {
        let last = Calendar.current.date(byAdding: .day, value: -daysAgo, to: Date())
        return FeedItem(id: UUID(), name: name, everyDays: every, last: last)
    }

    /// Shown only in the widget gallery and in Xcode previews.
    static var samples: [FeedItem] {
        [
            sample("Change the air filter", every: 90, daysAgo: 103),
            sample("Wash the sheets", every: 14, daysAgo: 12),
            sample("Replace my toothbrush", every: 90, daysAgo: 41)
        ]
    }
}

/// The app writes this list to the shared App Group; the widget reads it.
enum WidgetFeed {
    private static let key = "feed.v1"

    /// The shared folder this build was signed for. Sideloadly and AltStore can rename the
    /// App Group, so the signing profile is asked first; otherwise it is "group." plus
    /// the app's bundle ID, as in Config/*.entitlements.
    private static let defaults: UserDefaults? = {
        var bundleID = Bundle.main.bundleIdentifier ?? ""
        let suffix = ".widget"
        if bundleID.hasSuffix(suffix) { bundleID.removeLast(suffix.count) }
        let candidates = WidgetFeed.groupsInSigningProfile() + ["group." + bundleID]
        let group = candidates.first {
            FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
        }
        return group.flatMap { UserDefaults(suiteName: $0) }
    }()

    private static func groupsInSigningProfile() -> [String] {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url),
              let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8)),
              start.lowerBound < end.upperBound
        else { return [] }
        let plist = data.subdata(in: start.lowerBound..<end.upperBound)
        let profile = try? PropertyListSerialization.propertyList(from: plist, options: [], format: nil)
        let entitlements = (profile as? [String: Any])?["Entitlements"] as? [String: Any]
        return entitlements?["com.apple.security.application-groups"] as? [String] ?? []
    }

    static func save(_ items: [FeedItem]) {
        guard let data = try? JSONEncoder().encode(items) else { return }
        defaults?.set(data, forKey: key)
    }

    static func load() -> [FeedItem] {
        guard let data = defaults?.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([FeedItem].self, from: data)) ?? []
    }

    static func ranked(_ items: [FeedItem], now: Date) -> [FeedItem] {
        items.sorted { $0.status(now: now).rank > $1.status(now: now).rank }
    }
}
