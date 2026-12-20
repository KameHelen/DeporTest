
import SwiftUI
import FirebaseCore

@main
struct DeporTestApp: App {
    @StateObject private var appState: AppState

    init() {
        // Debe ejecutarse antes de usar cualquier servicio de Firebase.
        // Lee GoogleService-Info.plist (si falta, la app se cierra al arrancar).
        FirebaseApp.configure()
        _appState = StateObject(wrappedValue: AppState(rankingService: FirebaseRankingService()))
    }

    var body: some Scene {
        WindowGroup {
            SportsListView()
                .environmentObject(appState)
                .tint(AppTheme.primary)
        }
    }
}
