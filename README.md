# Last Time

Answers "when did I last do that?" for chores and upkeep, and reminds you when something is due again.

## Build it without a Mac

1. Put these files in a GitHub repository, with `.github` at the top level. Every push builds the app on one of GitHub's Macs.
2. Open the repository's Actions tab, pick the latest run, and download the `LastTime` file at the bottom. It holds `LastTime.ipa`, two screenshots and the build logs.
3. On Windows, open `LastTime.ipa` in Sideloadly, connect your iPhone, and sign in with your Apple ID to install it.

With a free Apple ID, repeat step 3 every 7 days. Private repositories use up your free GitHub Actions minutes, and Mac builds use them faster than Linux ones.

## Build it with Xcode

1. Open `LastTime.xcodeproj` in Xcode 16 or later.
2. Open Signing & Capabilities and choose your team for **both** targets, LastTime and LastTimeWidget. Use the same team for each. A free Apple ID works. Your team ID is added to the bundle IDs, so they won't clash with anyone else's. If the App Group shows in red, click the refresh button under it.
3. Plug in your iPhone (iOS 17 or later), select it, and press Run.

To add the widget, open the app once, then touch and hold the Home Screen, tap Edit, Add Widget, and search for Last Time. A Lock Screen version is there too.

With a free Apple ID, the app stops opening after 7 days. Press Run again to renew it. Your list stays on the phone as long as you don't delete the app.

## Files

- `TrackedItem.swift`: the saved data (SwiftData)
- `Shared/DueStatus.swift`: the date math, used by the app and the widget
- `Shared/WidgetFeed.swift`: the copy of your list that the widget reads
- `LastTimeWidget/LastTimeWidget.swift`: the widget
- `Store.swift`: the shared database for the app, Siri and notifications
- `Reminders.swift`: the 9 am reminder and its Done today button
- `SiriShortcuts.swift`: "Log ... in Last Time" and "When did I ... in Last Time"
- `Tests/main.swift`: checks for the date math, run on every push
- `ContentView.swift`, `ItemRow.swift`, `ItemSheets.swift`, `Shared/Theme.swift`: the screens

Everything stays on the phone. There is no account, network access or tracking.
