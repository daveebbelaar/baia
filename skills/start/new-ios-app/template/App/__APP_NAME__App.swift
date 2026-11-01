import SwiftData
import SwiftUI

@main
struct __APP_NAME__App: App {
    private let container = AppConfig.makeContainer()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .themed()
                .preferredColorScheme(AppConfig.colorScheme)
        }
        .modelContainer(container)
    }
}
