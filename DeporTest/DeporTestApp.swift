
import SwiftUI

@main
struct DeporTestApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            SportsListView()
                .environmentObject(appState)
                .tint(AppTheme.primary)
        }
    }
}
