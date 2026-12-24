import Foundation
import SwiftData

/// One thing you do now and then, plus every day you did it.
@Model
final class TrackedItem {
    var uid: UUID = UUID()
    var name: String = ""
    /// Days between repeats. 0 means "no schedule, just track it".
    var everyDays: Int = 0
    var remind: Bool = true
    /// Anything worth remembering for next time, such as a filter size.
    var note: String = ""
    /// Newest first.
    var log: [Date] = []

    init(name: String, everyDays: Int, remind: Bool, log: [Date], note: String = "", uid: UUID = UUID()) {
        self.uid = uid
        self.name = name
        self.everyDays = everyDays
        self.remind = remind
        self.note = note
        self.log = log.sorted(by: >)
    }

    func status(now: Date) -> DueStatus {
        DueStatus(last: log.first, everyDays: everyDays, now: now)
    }

    /// Log entries paired with the days since the entry before them.
    var entries: [LogEntry] {
        log.enumerated().map { index, date in
            let previous = index + 1 < log.count ? log[index + 1] : nil
            return LogEntry(date: date, gap: previous.map { DueStatus.days(from: $0, to: date) })
        }
    }

    var averageGap: Int? {
        let gaps = entries.compactMap(\.gap)
        guard !gaps.isEmpty else { return nil }
        return Int((Double(gaps.reduce(0, +)) / Double(gaps.count)).rounded())
    }
}

struct LogEntry: Identifiable {
    let date: Date
    let gap: Int?
    var id: Date { date }
}
