import SwiftData
import SwiftUI

@main
struct LastTimeApp: App {
    init() {
        Reminders.start()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .fontDesign(.rounded)
                .task {
                    #if DEBUG
                    Store.addDemoItems()
                    #endif
                }
        }
        .modelContainer(Store.container)
    }
}
