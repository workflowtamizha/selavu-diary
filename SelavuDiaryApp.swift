import SwiftUI

@main
struct SelavuDiaryApp: App {
    @StateObject private var store = MoneyStore()
    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(store)
        }
    }
}
