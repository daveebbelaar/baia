# SwiftUI patterns for iOS

Code that typechecks against the iOS 26 SDK with Swift 6 and main-actor
default isolation (the `new-ios-app` template). `Item` is the template's
SwiftData model (`title`, `isDone`, `createdAt`). Rename it to yours.
`Space`, `Radius`, `Motion`, and `Palette` come from `App/UI/Grid.swift`
and `App/UI/Theme.swift`.

Imports used across these snippets:

```swift
import SwiftData
import SwiftUI
```

## Contents

- Tab app with a search tab
- Bottom accessory on every tab
- Navigation stack with a typed path
- Restore the place on relaunch
- List rows: swipe, context menu, haptics
- Undo toast with SwiftData
- Search with scopes, suggestions, and recent searches
- Sheet that grows out of its button
- Floating glass controls
- Layout that follows the text size
- Form with a focus chain and the keyboard
- Haptics that carry meaning
- Full-screen cover
- More patterns

## Tab app with a search tab

Each tab holds its own `NavigationStack`. The search tab sits apart at the
trailing end of the tab bar and turns into a search field. `.searchable`
goes on the `TabView`.

```swift
struct ContentView: View {
    @State private var tab = AppConfig.startTab
    @State private var query = ""

    var body: some View {
        TabView(selection: $tab) {
            Tab("Items", systemImage: "checklist", value: .items) {
                ItemsView()
            }
            .accessibilityIdentifier("tab.items")

            Tab("Settings", systemImage: "gearshape", value: .settings) {
                SettingsView()
            }
            .accessibilityIdentifier("tab.settings")

            Tab(value: .search, role: .search) {
                NavigationStack {
                    SearchResults(query: query)
                        .navigationTitle("Search")
                }
            }
        }
        .searchable(text: $query, prompt: "Search Items")
        .tabBarMinimizeBehavior(.onScrollDown)  // for reading-heavy apps; drop it otherwise
    }
}
```

Add `case search` to `AppTab` in `Models.swift`, with a title and symbol,
so `-APP_TAB search` and `SnapshotTests` can open it.

## Bottom accessory on every tab

For something people control from every tab: a playing track, a running
timer. It sits above the tab bar and moves inline when the bar shrinks.

```swift
TabView { /* tabs */ }
    .tabViewBottomAccessory {
        NowPlayingBar()
    }

struct NowPlayingBar: View {
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        HStack(spacing: Space.md) {
            Text("Episode 12")
            if placement == .expanded { Spacer() }
            Button("Pause", systemImage: "pause.fill") { /* pause */ }
                .labelStyle(.iconOnly)
                .accessibilityIdentifier("player.pause")
        }
        .padding(.horizontal, Space.lg)
    }
}
```

It shows on every tab. Use it only for something that is always there.

## Navigation stack with a typed path

Push by value, never by building the destination inside the row. The path
is plain data, so it can be saved and a deep link can set it.

```swift
struct ItemsStack: View {
    @Query(sort: \Item.createdAt, order: .reverse) private var items: [Item]
    @State private var path: [PersistentIdentifier] = []

    var body: some View {
        NavigationStack(path: $path) {
            List(items) { item in
                NavigationLink(item.title, value: item.persistentModelID)
            }
            .navigationTitle("Items")
            .navigationDestination(for: PersistentIdentifier.self) { id in
                ItemDetail(id: id)
            }
        }
    }
}
```

## Restore the place on relaunch

`@SceneStorage` brings back UI state: the tab, the path, a scroll anchor.
Store ids, never the data itself. Let `-APP_TAB` win, so tests and
snapshots open where they ask.

```swift
struct ContentView: View {
    @SceneStorage("tab") private var savedTab = AppTab.items
    @State private var tab = AppConfig.startTab

    var body: some View {
        TabView(selection: $tab) { /* tabs */ }
            .onAppear {
                if UserDefaults.standard.string(forKey: "APP_TAB") == nil { tab = savedTab }
            }
            .onChange(of: tab) { savedTab = tab }
    }
}

// In ItemsStack: save and restore the path as JSON.
@SceneStorage("items.path") private var savedPath: Data?

.onAppear {
    if let savedPath, let ids = try? JSONDecoder().decode([PersistentIdentifier].self, from: savedPath) {
        path = ids
    }
}
.onChange(of: path) { savedPath = try? JSONEncoder().encode(path) }
```

## List rows: swipe, context menu, haptics

Leading swipe toggles, trailing swipe deletes, the context menu holds the
same actions plus Share, and a haptic confirms completion.

```swift
ForEach(items) { item in
    Label(item.title, systemImage: item.isDone ? "checkmark.circle.fill" : "circle")
        .contentTransition(.symbolEffect(.replace))
        .swipeActions(edge: .leading) {
            Button(item.isDone ? "Not Done" : "Done", systemImage: "checkmark") {
                withAnimation { item.isDone.toggle() }
            }
            .tint(.green)
        }
        .swipeActions(edge: .trailing) {
            Button("Delete", systemImage: "trash", role: .destructive) { delete(item) }
        }
        .contextMenu {
            Button(item.isDone ? "Mark Not Done" : "Mark Done", systemImage: "checkmark") {
                withAnimation { item.isDone.toggle() }
            }
            ShareLink(item: item.title)
            Divider()
            Button("Delete", systemImage: "trash", role: .destructive) { delete(item) }
        } preview: {
            Text(item.title)
                .font(.title3)
                .padding(Space.lg)
        }
        .sensoryFeedback(.success, trigger: item.isDone) { _, done in done }
        .accessibilityIdentifier("item.\(item.title)")
}
```

## Undo toast with SwiftData

A delete acts at once, then a toast offers Undo for five seconds. Register
the reverse yourself on the environment's undo manager. SwiftData's
automatic undo failed to save reverted values in testing on the Mac (the
next fetch returned the old state), so do not rely on it.

```swift
struct ItemList: View {
    @Environment(\.modelContext) private var context
    @Environment(\.undoManager) private var undoManager
    @Query(sort: \Item.createdAt, order: .reverse) private var items: [Item]
    @State private var toast: Toast?

    var body: some View {
        List { /* rows that call delete(_:) */ }
            .safeAreaInset(edge: .bottom) {
                if let toast {
                    UndoToast(message: toast.message) {
                        undoManager?.undo()
                        self.toast = nil
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(Motion.standard, value: toast)
            .task(id: toast) {
                guard toast != nil else { return }
                try? await Task.sleep(for: .seconds(5))
                toast = nil
            }
    }

    private func delete(_ item: Item) {
        let title = item.title, isDone = item.isDone, createdAt = item.createdAt
        context.delete(item)
        undoManager?.registerUndo(withTarget: context) { context in
            context.insert(Item(title: title, isDone: isDone, createdAt: createdAt))
        }
        undoManager?.setActionName("Delete Item")
        toast = Toast(message: "Deleted \u{201C}\(title)\u{201D}")
        AccessibilityNotification.Announcement("Item deleted. Undo is available.").post()
    }
}

struct Toast: Equatable {
    let id = UUID()
    let message: String
}

struct UndoToast: View {
    let message: String
    let undo: () -> Void

    var body: some View {
        HStack(spacing: Space.md) {
            Text(message)
                .font(.subheadline)
                .lineLimit(2)
            Button("Undo", action: undo)
                .bold()
                .frame(minHeight: Space.hitTarget)
                .accessibilityIdentifier("toast.undo")
        }
        .padding(.horizontal, Space.lg)
        .glassEffect(.regular, in: .capsule)  // a floating control, so glass is right
        .padding(.bottom, Space.sm)
    }
}
```

Test it in `UITests/FlowTests.swift`: delete, tap `toast.undo`, and check
the row is back.

## Search with scopes, suggestions, and recent searches

Search starts broad, a scope bar narrows it, recent searches show before
typing with a way to clear them, and no results shows the query
(design-rules.md rules 55 and 56).

```swift
enum SearchScope: String, CaseIterable, Identifiable {
    case all = "All", open = "Open"
    var id: Self { self }
}

struct SearchPage: View {
    @Query(sort: \Item.createdAt, order: .reverse) private var items: [Item]
    @State private var query = ""
    @State private var scope = SearchScope.all
    @AppStorage("recentSearches") private var recentStore = ""

    private var recent: [String] { recentStore.split(separator: "\n").map(String.init) }

    private var results: [Item] {
        items.filter { item in
            (scope == .all || !item.isDone)
                && (query.isEmpty || item.title.localizedStandardContains(query))
        }
    }

    var body: some View {
        NavigationStack {
            List(results) { item in Text(item.title) }
                .overlay {
                    if !query.isEmpty && results.isEmpty {
                        ContentUnavailableView.search(text: query)  // shows the query, so typos show
                    }
                }
                .navigationTitle("Search")
                .searchable(text: $query, prompt: "Search Items")
                .searchScopes($scope) {
                    ForEach(SearchScope.allCases) { Text($0.rawValue).tag($0) }
                }
                .searchSuggestions {
                    if query.isEmpty {
                        ForEach(recent.prefix(5), id: \.self) { term in
                            Text(term).searchCompletion(term)
                        }
                        if !recent.isEmpty {
                            Button("Clear Recent Searches") { recentStore = "" }
                        }
                    }
                }
                .onSubmit(of: .search) { remember(query) }
        }
    }

    private func remember(_ term: String) {
        let term = term.trimmingCharacters(in: .whitespaces)
        guard !term.isEmpty else { return }
        recentStore = ([term] + recent.filter { $0 != term }).prefix(10).joined(separator: "\n")
    }
}
```

## Sheet that grows out of its button

On iOS 26 a sheet can morph out of the toolbar button that opened it.
Mark the item as the source and give the sheet a zoom transition.

```swift
struct ItemsScreen: View {
    @Namespace private var transition
    @State private var isAdding = false

    var body: some View {
        NavigationStack {
            ItemList()
                .navigationTitle("Items")
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Add Item", systemImage: "plus") { isAdding = true }
                            .accessibilityIdentifier("items.add")
                    }
                    .matchedTransitionSource(id: "add", in: transition)
                }
                .sheet(isPresented: $isAdding) {
                    ItemEditor()
                        .presentationDetents([.medium, .large])
                        .presentationDragIndicator(.visible)
                        .navigationTransition(.zoom(sourceID: "add", in: transition))
                }
        }
    }
}
```

The sheet itself: `NavigationStack`, inline title that names the task,
Cancel in `.cancellationAction`, Save in `.confirmationAction`, Save
disabled until the input is valid. The template's `ItemEditor` is the
model. iOS 26 also has `Button(role: .close)` and `Button(role: .confirm)`,
which draw the standard xmark and checkmark buttons.

## Floating glass controls

Only where no bar fits: over a camera, a map, or a canvas. A single
button uses a glass button style. Several neighbors share one
`GlassEffectContainer`, so they blend and morph together.

```swift
Color.black
    .ignoresSafeArea()  // the background only
    .overlay(alignment: .bottomTrailing) {
        Button("Add Item", systemImage: "plus") { isAdding = true }
            .labelStyle(.iconOnly)                 // VoiceOver still reads "Add Item"
            .font(.title2)
            .frame(minWidth: Space.hitTarget, minHeight: Space.hitTarget)
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.circle)
            .padding(Space.margin)
            .accessibilityIdentifier("camera.add")
    }

struct EditBar: View {
    var body: some View {
        GlassEffectContainer(spacing: Space.md) {
            HStack(spacing: Space.md) {
                Button("Bold", systemImage: "bold") { /* toggle */ }
                    .frame(width: Space.hitTarget, height: Space.hitTarget)
                    .glassEffect(.regular.interactive(), in: .circle)
                Button("Italic", systemImage: "italic") { /* toggle */ }
                    .frame(width: Space.hitTarget, height: Space.hitTarget)
                    .glassEffect(.regular.interactive(), in: .circle)
            }
            .labelStyle(.iconOnly)
        }
    }
}
```

## Layout that follows the text size

At accessibility sizes a row of title and value runs out of room. Stack
it. Custom sizes scale with `@ScaledMetric`.

```swift
struct StatRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var iconSize = 28.0
    let title: String
    let value: String

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xs))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.md))
        layout {
            Label {
                Text(title)
            } icon: {
                Image(systemName: "flame")
                    .frame(width: iconSize)
            }
            if !typeSize.isAccessibilitySize { Spacer() }
            Text(value)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }
}
```

`ViewThatFits` is the other tool: it picks the first child that fits the
width. Check the result at AX5 (SKILL.md, "Review set").

## Form with a focus chain and the keyboard

The right keyboard per field, Return moves on, the last field ends with
Done, and dragging the form puts the keyboard away.

```swift
struct ContactForm: View {
    enum Field: Hashable { case name, email, notes }
    @State private var name = ""
    @State private var email = ""
    @State private var notes = ""
    @FocusState private var focus: Field?

    var body: some View {
        Form {
            TextField("Name", text: $name)
                .textContentType(.name)
                .submitLabel(.next)
                .focused($focus, equals: .name)
                .onSubmit { focus = .email }
            TextField("Email", text: $email, prompt: Text("name@example.com"))
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
                .focused($focus, equals: .email)
                .onSubmit { focus = .notes }
            TextField("Notes", text: $notes, axis: .vertical)
                .lineLimit(3...6)
                .focused($focus, equals: .notes)
        }
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
        }
    }
}
```

## Haptics that carry meaning

One haptic per meaningful change, chosen by what happened.

```swift
Picker("Show", selection: $filter) { /* options */ }
    .pickerStyle(.segmented)
    .sensoryFeedback(.selection, trigger: filter)
    .sensoryFeedback(trigger: result) { _, new in
        switch new {
        case .saved: .success
        case .failed: .error
        case .idle: nil
        }
    }
```

## Full-screen cover

For a player, a camera, or a focused multi-step flow. It always has a
visible way out.

```swift
Button("Play") { showPlayer = true }
    .fullScreenCover(isPresented: $showPlayer) {
        NavigationStack {
            PlayerView()
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") { showPlayer = false }
                            .accessibilityIdentifier("player.close")
                    }
                }
        }
    }
```

## More patterns

- **Concentric corners.** Give the container a shape with
  `.containerShape(.rect(cornerRadius: Radius.lg))`; a child drawn with
  `ConcentricRectangle()` then follows it at any padding.
- **A sheet that works with the screen behind it** (a map with results):
  `.presentationDetents([.height(200), .medium, .large])` and
  `.presentationBackgroundInteraction(.enabled(upThrough: .medium))`.
- **A small popover on iPhone.** A popover becomes a sheet on iPhone. For
  a small choice tied to one control (a date), keep it a popover with
  `.presentationCompactAdaptation(.popover)`.
- **Pull to refresh.** `.refreshable { await load() }` on the `List`, only
  when the content changes outside the app.
- **Share.** `ShareLink(item:)` in the toolbar or the context menu. It
  opens the system share sheet.
