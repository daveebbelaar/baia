import SwiftUI

struct SettingsView: View {
    @State private var store = ThemeStore.shared

    var body: some View {
        NavigationStack {
            Form {
                Section("Appearance") {
                    Picker("Accent Color", selection: $store.themeID) {
                        ForEach(Theme.all) { theme in
                            Label {
                                Text(theme.name)
                            } icon: {
                                Image(systemName: "circle.fill")
                                    .foregroundStyle(theme.accent)
                            }
                            .tag(theme.id)
                        }
                    }
                    .pickerStyle(.navigationLink)
                    .accessibilityIdentifier("settings.accent")
                }

                Section("About") {
                    LabeledContent("Version", value: Self.version)
                        .accessibilityIdentifier("settings.version")
                }
            }
            .navigationTitle(AppTab.settings.title)
        }
    }

    private static var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }
}
