# Settings screen

How to build and structure the app's settings. The template already has
one: `App/SettingsView.swift`, a Settings tab with an accent picker and the
version. Grow it; do not replace it.

## Contents

- Where settings live
- Structure
- Rows
- Permissions
- Check

## Where settings live

- In the app, on one screen people can find: the template's Settings tab.
  An app with four real tabs moves Settings out of the tab bar into a sheet
  opened by a `gearshape` button in the first tab's top bar.
- Options that belong to one screen (sort, filter, show completed) live on
  that screen, in its toolbar `Menu`, not in Settings.
- Do not repeat a system setting (text size, light or dark mode, language)
  unless the owner asks for it. Light and dark follow the iPhone; Apple
  advises against an app-only appearance setting.
- Keep the app's options in the app. Most apps need no Settings bundle in
  the Settings app. Open the app's page there, for permissions, with
  `UIApplication.openSettingsURLString`.

## Structure

- A `NavigationStack` with one `Form`, titled "Settings" with a large
  title.
- `Section("Name")` per topic, in this order: the app's main options,
  Appearance (accent), Notifications, Permissions, Data (export, reset),
  About (version, support, privacy policy).
- A topic with more than about five rows gets its own pushed screen: a
  `NavigationLink` row with the topic's name, which opens another `Form`.
- Settings apply at once. No Save, Apply, or Cancel button. In a Settings
  sheet the only button is Done, top trailing.
- `@AppStorage` for simple values, so every view that reads a setting
  updates by itself.

```swift
NavigationStack {
    Form {
        Section {
            Toggle("Show completed items", isOn: $showCompleted)
                .accessibilityIdentifier("settings.showCompleted")
        } footer: {
            Text("Completed items stay at the bottom of the list.")
        }
        Section("Appearance") { /* the template's accent picker */ }
        Section("About") { /* the template's version row */ }
    }
    .navigationTitle("Settings")
}
```

## Rows

- Labels say what the setting does, as a statement: "Show completed
  items", not "Completed" or "Enable completed". Describe the on state.
- Help text goes in the section footer, never in the row label.
- On and off: `Toggle`. Choices: a `Picker`, with
  `.pickerStyle(.navigationLink)` for more than about four options (the
  template's accent picker), `.menu` for a few short ones, `.inline` when
  people should see all options at once. A segmented control belongs in a
  screen's content, not in Settings rows.
- A value or a custom control on the trailing edge: `LabeledContent`.
- A setting that cannot be used right now is disabled, with the reason in
  the footer.
- Links out (support, privacy policy) are `Link` rows in About.
- Destructive buttons (Reset, Delete All Data) go last, alone in their own
  section, with `role: .destructive` and a `.confirmationDialog`.
- Every row gets `.accessibilityIdentifier("settings.<name>")`.

## Permissions

Each permission the app uses gets one row in Permissions: its state
("Allowed", "Not Allowed", "Not Asked") and one button. Before the first
ask, the button asks. After a denial, the button opens the app's page in
the Settings app:

```swift
@Environment(\.openURL) private var openURL

Button("Open Settings") {
    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
}
.accessibilityIdentifier("settings.openSystemSettings")
```

Never fire a permission prompt from the Settings screen's appear. The
person taps first. Purpose strings and timing: call the Skill tool with
`ux-design` (writing.md, "Permissions").

## Check

Add each Settings screen and pushed topic to `UITests/SnapshotTests.swift`,
run `tools/snap.sh`, and open the `settings-*` PNGs. In each one:

- Every label is a statement, and help text sits in footers.
- Trailing values line up, and nothing truncates at AX5 text.
- No Save button, and a destructive row sits alone at the bottom.
- On the iPhone SE the screen scrolls, and its last row clears the tab
  bar.
