# Where a feature opens

Code for each row of the surface table in [SKILL.md](SKILL.md). It
typechecks against the iOS 26 SDK with Swift 6 and main-actor default
isolation (the `new-ios-app` template). `Item` is the template's SwiftData
model, with a `dueDate: Date = Date.now` property added for the menu and
popover examples. `Space` comes from `App/UI/Grid.swift`.

## Contents

- Inline
- Push
- Menu
- Popover (a sheet on iPhone)
- Sheet
- Sheet beside the content
- Full-screen cover
- Tab
- Confirmation dialog
- Alert
- Status instead of an alert
- Unsaved changes

## Inline

Use for one value on something already on screen. No surface opens, so
nothing needs closing. Save when people tap Return or leave the field.

```swift
struct ItemRow: View {
    @Bindable var item: Item
    @FocusState private var editing: Bool

    var body: some View {
        TextField("Title", text: $item.title)
            .focused($editing)
            .submitLabel(.done)
            .onSubmit { editing = false }
            .accessibilityIdentifier("item.title")
    }
}
```

## Push

Use to show more of one item people picked. The detail gets the full
screen, the tab bar stays, and the back button or an edge swipe returns.
Push by value, so the path can be saved and deep links can set it.

```swift
NavigationStack {
    List(items) { item in
        NavigationLink(item.title, value: item.persistentModelID)
    }
    .navigationDestination(for: PersistentIdentifier.self) { id in
        ItemDetail(id: id)
    }
}
```

Never push a form that needs Save and Cancel. That is a sheet.

## Menu

Use for a few related choices tied to one control: sort order, a quick
due date, a filter. It closes when people pick an item or tap outside.

```swift
Menu {
    Button("Today") { item.dueDate = .now }
    Button("Tomorrow") { item.dueDate = .now.addingTimeInterval(86_400) }
    Divider()
    Button("Pick a Date") { pickingDate = true }
} label: {
    Label("Due Date", systemImage: "calendar")
}
.accessibilityIdentifier("item.dueDate")
```

For one value from a list, a `Picker` with `.pickerStyle(.menu)` does the
same and shows the current value.

## Popover (a sheet on iPhone)

On iPhone a `.popover` shows as a sheet. Design it as a sheet. Keep it a
real popover only for a small choice tied to one control:

```swift
Button("Due Date", systemImage: "calendar") { pickingDate = true }
    .popover(isPresented: $pickingDate) {
        DatePicker("Due Date", selection: $item.dueDate, displayedComponents: .date)
            .datePickerStyle(.graphical)
            .labelsHidden()
            .padding(Space.lg)
            .presentationCompactAdaptation(.popover)
    }
```

It never holds a warning and never opens a second popover.

## Sheet

Use for one short task that must finish or cancel before going on: a few
fields, one screen. Detents fit the content. On iOS 26 a partial sheet
floats inset on glass; keep the system background.

```swift
.sheet(isPresented: $renaming) {
    NavigationStack {
        Form {
            TextField("Name", text: $draft)
                .accessibilityIdentifier("rename.name")
        }
        .navigationTitle("Rename Project")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", role: .cancel) { renaming = false }
                    .accessibilityIdentifier("rename.cancel")
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Rename") { project.name = draft; renaming = false }
                    .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityIdentifier("rename.save")
            }
        }
    }
    .presentationDetents([.medium])
}
```

- Cancel always comes with the confirming action. A sheet that only shows
  information has one button, Done, or a Close button (`xmark`).
- `.medium` for a few fields, `.large` for a form, both when people may
  want more room. Add `.presentationDragIndicator(.visible)` when it
  resizes.
- A sheet whose one job is typing focuses its field on appear (the
  template's `ItemEditor`).
- A sheet that grows a second screen of its own may push inside its
  `NavigationStack`. A sheet that grows tabs or a sidebar is the wrong
  surface.

## Sheet beside the content

Use when people work with the sheet and the screen behind it together:
results over a map, a tool over a canvas. It rests at a small detent and
never blocks the background.

```swift
.sheet(isPresented: .constant(true)) {
    ResultsList()
        .presentationDetents([.height(200), .medium, .large])
        .presentationBackgroundInteraction(.enabled(upThrough: .medium))
        .interactiveDismissDisabled()
}
```

## Full-screen cover

Use for an immersive or multi-step task that needs all the attention: a
camera, a player, a guided setup. It hides the tab bar, so it always has a
visible way out.

```swift
.fullScreenCover(isPresented: $recording) {
    NavigationStack {
        RecorderView()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { recording = false }
                        .accessibilityIdentifier("recorder.close")
                }
            }
    }
}
```

## Tab

A place people come back to (Today, Library, a project list) is a tab, not
a sheet. Add the case to `AppTab` in `Models.swift` and a `Tab` in
`ContentView`, so `-APP_TAB <tab>` and `SnapshotTests` can open it. Tab
rules: call the Skill tool with `ios-design` (navigation.md).

## Confirmation dialog

Use for a few actions on what people just tapped, or a rare destructive
action that cannot be undone. For undoable actions, act at once and offer
Undo. The title asks the question, the button repeats the verb, and the
system adds Cancel. Attach it to the button that opens it.

```swift
Button("Delete All", systemImage: "trash", role: .destructive) { confirmDelete = true }
    .confirmationDialog("Delete All Items?", isPresented: $confirmDelete, titleVisibility: .visible) {
        Button("Delete All Items", role: .destructive) { deleteAll() }
    } message: {
        Text("You can't undo this action.")
    }
```

## Alert

Use for a problem people must act on now. The title says what happened.
The message, if any, says what to do.

- Never at launch, never only to inform, and never for a common delete
  that Undo covers.
- At most two or three buttons. Avoid "OK" except for a purely
  informational alert. A Cancel button gets `role: .cancel`, and the
  system places it.

```swift
.alert("Unable to Export", isPresented: $exportFailed) {
    Button("Try Again") { export() }
    Button("Cancel", role: .cancel) {}
} message: {
    Text("The file is too large to share. Try a shorter date range.")
}
```

## Status instead of an alert

Information that needs no action goes where it applies. Offline, show the
cached content and a quiet label.

```swift
.safeAreaInset(edge: .top) {
    if isOffline {
        Label("Offline. Changes save when you reconnect.", systemImage: "wifi.slash")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(Space.sm)
    }
}
```

## Unsaved changes

Ask before closing only when people would lose what they typed. Block the
swipe down while there is a draft, and offer to keep it.

```swift
Button("Cancel", role: .cancel) {
    if draft.isEmpty { dismiss() } else { confirmDiscard = true }
}
.confirmationDialog("Discard This Note?", isPresented: $confirmDiscard) {
    Button("Discard Changes", role: .destructive) { dismiss() }
    Button("Keep Editing", role: .cancel) {}
}

// On the sheet's content:
.interactiveDismissDisabled(!draft.isEmpty)
```
