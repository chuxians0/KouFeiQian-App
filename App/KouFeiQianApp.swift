import SwiftUI
import SwiftData

@main
struct KouFeiQianApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.locale, Locale(identifier: "zh_CN"))
        }
        .modelContainer(for: [SubscriptionItem.self, BankCardItem.self, LedgerEntry.self])
    }
}
