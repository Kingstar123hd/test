import Foundation

/// Works out where an item stands today. Everything is counted in calendar days,
/// so something done at 11 pm yesterday reads "1 day ago" this morning.
struct DueStatus {
    enum Level { case untimed, fresh, soon, late }

    let daysSince: Int?
    let daysLeft: Int?
    let progress: Double
    let level: Level
    let text: String

    init(last: Date?, everyDays: Int, now: Date = Date(), calendar: Calendar = .current) {
        guard let last else {
            daysSince = nil
            daysLeft = nil
            progress = 0
            level = .untimed
            text = "Not done yet"
            return
        }
        let since = Self.days(from: last, to: now, calendar: calendar)
        daysSince = since

        guard everyDays > 0 else {
            daysLeft = nil
            progress = 0
            level = .untimed
            text = "No schedule"
            return
        }
        let left = everyDays - since
        let share = min(max(Double(since) / Double(everyDays), 0), 1)
        daysLeft = left
        progress = share
        level = left <= 0 ? .late : (share >= 0.8 ? .soon : .fresh)

        if left < 0 {
            text = "Due \(Self.count(-left)) ago"
        } else if left == 0 {
            text = "Due today"
        } else if left == 1 {
            text = "Due tomorrow"
        } else if left <= 30 {
            text = "Due in \(left) days"
        } else {
            let due = calendar.date(byAdding: .day, value: everyDays, to: last) ?? last
            let sameYear = calendar.isDate(due, equalTo: now, toGranularity: .year)
            text = "Due " + (sameYear
                ? due.formatted(.dateTime.month(.abbreviated).day())
                : due.formatted(.dateTime.month(.abbreviated).day().year()))
        }
    }

    /// Most urgent first. Items without a schedule go last, longest wait first.
    var rank: Double {
        guard let daysSince else { return -2_000_000 }
        guard let daysLeft else { return -1_000_000 + Double(daysSince) }
        return Double(daysSince) / Double(max(daysSince + daysLeft, 1))
    }

    static func days(from start: Date, to end: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: start),
            to: calendar.startOfDay(for: end)
        ).day ?? 0
    }

    static func count(_ days: Int) -> String {
        days == 1 ? "1 day" : "\(days) days"
    }
}
