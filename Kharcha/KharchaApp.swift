import SwiftUI

@main
struct KharchaApp: App {
    @AppStorage("theme_mode") private var themeMode = 0

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(
                    themeMode == 1 ? .light : (themeMode == 2 ? .dark : nil)
                )
        }
    }
}
