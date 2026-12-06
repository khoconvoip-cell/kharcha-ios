import SwiftUI

@main
struct KharchaApp: App {
    @AppStorage("theme_mode") private var themeMode = 0
    @Environment(\.scenePhase) private var scenePhase

    /// Whether the previous run left a diagnostics report behind.
    @State private var showStaleWarning = false

    init() {
        // Must run before any UI so an uncaught-exception handler is installed early.
        if Diagnostics.beginSession() != nil {
            _showStaleWarning = State(initialValue: true)
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(
                    themeMode == 1 ? .light : (themeMode == 2 ? .dark : nil)
                )
                .sheet(isPresented: $showStaleWarning) { DiagnosticsView() }
                .onChange(of: scenePhase) { _, phase in
                    // Reaching the background is the closest thing to a clean exit
                    // iOS offers; a crash or a trap never gets here.
                    if phase == .background { Diagnostics.markCleanExit() }
                }
        }
    }
}
