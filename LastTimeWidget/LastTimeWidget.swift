import SwiftUI
import WidgetKit

@main
struct LastTimeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LastTimeWidget", provider: DueProvider()) { entry in
            DueWidgetView(entry: entry)
                .fontDesign(.rounded)
                .containerBackground(for: .widget) { Color.ground }
        }
        .configurationDisplayName("What's due")
        .description("The things you've put off the longest.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
        .contentMarginsDisabled()
    }
}

struct DueEntry: TimelineEntry {
    let date: Date
    let items: [FeedItem]
}

struct DueProvider: TimelineProvider {
    func placeholder(in context: Context) -> DueEntry {
        DueEntry(date: Date(), items: FeedItem.samples)
    }

    func getSnapshot(in context: Context, completion: @escaping (DueEntry) -> Void) {
        let saved = WidgetFeed.load()
        let items = saved.isEmpty && context.isPreview ? FeedItem.samples : saved
        completion(DueEntry(date: Date(), items: items))
    }

    /// One entry per day for a week, so the counts roll over at midnight
    /// even if the app isn't opened.
    func getTimeline(in context: Context, completion: @escaping (Timeline<DueEntry>) -> Void) {
        let items = WidgetFeed.load()
        let now = Date()
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        var dates: [Date] = [now]
        for offset in 1...6 {
            if let midnight = calendar.date(byAdding: .day, value: offset, to: today) {
                dates.append(midnight)
            }
        }
        let entries = dates.map { DueEntry(date: $0, items: items) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct DueWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DueEntry

    private var ranked: [FeedItem] { WidgetFeed.ranked(entry.items, now: entry.date) }

    var body: some View {
        if let first = ranked.first {
            switch family {
            case .accessoryRectangular:
                LockScreenItem(name: first.name, status: first.status(now: entry.date))
            case .systemMedium:
                VStack(spacing: 2) {
                    ForEach(ranked.prefix(3)) { item in
                        WidgetRow(name: item.name, status: item.status(now: entry.date))
                    }
                }
            default:
                SmallItem(name: first.name, status: first.status(now: entry.date))
            }
        } else {
            Text("Open Last Time to add something")
                .font(.headline)
                .multilineTextAlignment(.center)
                .padding()
        }
    }
}

private extension DueStatus {
    var fill: Color {
        switch level {
        case .late: return .late
        case .soon: return .soon
        case .fresh, .untimed: return .fresh
        }
    }

    var textColor: Color { level == .late ? .onLate : .ink }

    var countText: String {
        guard let daysSince else { return "–" }
        return daysSince <= 0 ? "Today" : "\(daysSince)"
    }
}

/// Fills from the left as the due date gets closer, like the rows in the app.
private struct FillBackground: View {
    let status: DueStatus

    var body: some View {
        ZStack {
            Color.track
            status.fill.scaleEffect(x: CGFloat(max(status.progress, 0.0001)), y: 1, anchor: .leading)
        }
    }
}

private struct SmallItem: View {
    let name: String
    let status: DueStatus

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name)
                .font(.headline.weight(.bold))
                .lineLimit(2)
            Spacer(minLength: 4)
            Text(status.countText)
                .font(.system(size: 48, weight: .heavy, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(status.text)
                .font(.footnote)
                .lineLimit(1)
        }
        .foregroundStyle(status.textColor)
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(FillBackground(status: status))
    }
}

private struct WidgetRow: View {
    let name: String
    let status: DueStatus

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text(name).font(.subheadline.weight(.bold)).lineLimit(1)
                Text(status.text).font(.caption).lineLimit(1)
            }
            Spacer(minLength: 8)
            Text(status.countText)
                .font(.title2.weight(.heavy))
                .monospacedDigit()
        }
        .foregroundStyle(status.textColor)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(FillBackground(status: status))
    }
}

private struct LockScreenItem: View {
    let name: String
    let status: DueStatus

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(name).font(.headline).lineLimit(1)
            Text(status.text).font(.subheadline)
            ProgressView(value: status.progress)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Medium", as: .systemMedium) {
    LastTimeWidget()
} timeline: {
    DueEntry(date: Date(), items: FeedItem.samples)
}
