import SwiftUI

struct ContentView: View {
    @State private var tab = AppConfig.startTab

    var body: some View {
        TabView(selection: $tab) {
            Tab(AppTab.items.title, systemImage: AppTab.items.symbol, value: .items) {
                ItemsView()
            }
            .accessibilityIdentifier("tab.items")

            Tab(AppTab.settings.title, systemImage: AppTab.settings.symbol, value: .settings) {
                SettingsView()
            }
            .accessibilityIdentifier("tab.settings")
        }
    }
}
