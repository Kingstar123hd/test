import Foundation

// Run by .github/workflows/build.yml. Checks the date math the whole app rests on.
var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
var failures = 0

func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

func check(_ name: String, _ passed: Bool) {
    print(passed ? "ok   \(name)" : "FAIL \(name)")
    if !passed { failures += 1 }
}

func status(_ last: Date?, every: Int, now: Date = day(2026, 12, 24)) -> DueStatus {
    DueStatus(last: last, everyDays: every, now: now, calendar: calendar)
}

let overdue = status(day(2026, 9, 12), every: 90)
check("103 days since Sep 12", overdue.daysSince == 103)
check("overdue text", overdue.text == "Due 13 days ago" && overdue.level == .late && overdue.progress == 1)

let soon = status(day(2026, 12, 12), every: 14)
check("due in 2 days", soon.daysLeft == 2 && soon.text == "Due in 2 days" && soon.level == .soon)
check("due today", status(day(2026, 12, 17), every: 7).text == "Due today")
check("due tomorrow", status(day(2026, 12, 18), every: 7).text == "Due tomorrow")
check("done today", status(day(2026, 12, 24, hour: 1), every: 7).daysSince == 0)

let lateNight = status(day(2026, 12, 23, hour: 23), every: 7, now: day(2026, 12, 24, hour: 1))
check("11 pm to 1 am counts as 1 day", lateNight.daysSince == 1)

let clockChange = status(day(2026, 10, 31), every: 7, now: day(2026, 11, 2, hour: 0))
check("clock change doesn't lose a day", clockChange.daysSince == 2)

check("no schedule", status(day(2026, 12, 15), every: 0).text == "No schedule")
check("never done", status(nil, every: 30).daysSince == nil)
check("overdue sorts before due soon", overdue.rank > soon.rank)
check("due soon sorts before no schedule", soon.rank > status(day(2020, 1, 1), every: 0).rank)

print(failures == 0 ? "All passed" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)
