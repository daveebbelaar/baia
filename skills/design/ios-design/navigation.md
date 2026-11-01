# Navigation

Tabs, navigation stacks, toolbars, search, and menus for an iPhone app on
iOS 26. Every API named here typechecks against the iOS 26 SDK. Liquid
Glass changes how bars look between iOS releases: snapshot the bars after
each Xcode update.

## Contents

- Pick the structure
- Tab bar
- Navigation stack
- Navigation bar
- Toolbar items
- Bottom toolbar
- Search
- Menus and context menus
- Not macOS
- Review
- Example
- Sources

## Pick the structure

| The app | Structure |
| --- | --- |
| Two to five places people switch between (Today, Library, Settings) | `TabView` with `Tab`, one `NavigationStack` per tab |
| One main list and its details (a notes app, a reader) | One `NavigationStack`, no tab bar, actions in a bottom toolbar |
| One screen that does one thing (a timer, a converter) | One view, maybe a `NavigationStack` for its title and Settings |

- More than five places means the structure is wrong, not that the tab bar
  needs a More tab. Merge places, or make some of them filters.
- Settings is a tab in the template. In an app with four real tabs, move
  Settings to a sheet from a toolbar button on the first tab instead
  (settings.md).

## Tab bar

- `TabView(selection:)` with `Tab(title, systemImage:, value:)`. The value
  is an `AppTab` case, so `-APP_TAB` and `SnapshotTests` can open any tab.
- Titles are short nouns: "Today", "Library". SF Symbols in the outline
  form; the system fills them where it fits.
- On iOS 26 the tab bar floats on glass over the content. Never put a
  background behind it.
- `Tab(value:role: .search)` adds the search tab, set apart at the
  trailing end. It turns into a search field when selected.
- `.tabBarMinimizeBehavior(.onScrollDown)` shrinks the bar while people
  scroll down, for reading and browsing apps. Leave the default for apps
  people switch tabs in often.
- `.tabViewBottomAccessory` holds one control that applies everywhere (now
  playing, a running timer). It reads `tabViewBottomAccessoryPlacement` to
  lay out for the full and the inline size.
- `.badge(count)` on a `Tab` only for new items that need attention.
- Each tab keeps its own stack and scroll position when people switch.
- Every `Tab` gets `.accessibilityIdentifier("tab.<name>")`.

## Navigation stack

- `NavigationStack(path:)` with a typed path, and
  `.navigationDestination(for:)` per type. Rows push with
  `NavigationLink(title, value:)`.
- Push for "show me more of this item". A sheet for "do a short task".
  Never push a form that needs Save and Cancel.
- At most three levels in one tab. Past that, use a filter or search.
- Swipe from the leading edge goes back. Never turn it off, never replace
  the back button.
- `.navigationDestination(isPresented:)` for a push that is not driven by
  a row, like a "See All" button.

## Navigation bar

- `.navigationTitle` names the content in a word or two, never the app.
- Large title (the default) on a tab's root screen. Inline
  (`.navigationBarTitleDisplayMode(.inline)`) on pushed screens and
  sheets.
- `.toolbarTitleMenu { }` turns the title into a menu, for switching
  between a few views of the same content (All, Flagged).
- No `.toolbarBackground` or custom bar colors. The automatic scroll edge
  effect keeps the bar legible over content.

## Toolbar items

| Placement | What goes there |
| --- | --- |
| `.primaryAction` (top trailing) | The screen's main action: Add, Edit, Share |
| `.cancellationAction` (sheet, top leading) | Cancel, or Close (`xmark`) |
| `.confirmationAction` (sheet, top trailing) | Save, Done, Add |
| `.topBarLeading` | Rarely. A filter or a profile button on a tab root |
| `.bottomBar` | Actions on the current content in an app with no tab bar |
| `.keyboard` | Done, or field navigation, above the keyboard |
| `.principal` | A custom title view. Rare |

- Neighbors share one glass capsule. `ToolbarSpacer(.fixed)` splits
  groups with different jobs; `ToolbarSpacer(.flexible)` pushes items
  apart. `.sharedBackgroundVisibility(.hidden)` takes one item out of its
  capsule.
- Write `Button("Add Item", systemImage: "plus")`, so the title reaches
  VoiceOver and the overflow, even though only the symbol shows.
- A symbol first. Text only when no symbol fits ("Edit", "Select").
- At most one prominent item (Save, Send), trailing. "Add" is not a
  prominent action.
- Extra actions: one `Menu("More", systemImage: "ellipsis")`, trailing.
- No Settings button on screens that already have a Settings tab.
- Every item gets `.accessibilityIdentifier("<screen>.<action>")`.

## Bottom toolbar

- In an app without a tab bar, actions on the current content go in a
  bottom toolbar, in reach of the thumb: Mail puts search and compose
  there.
- With a tab bar, keep actions in the navigation bar. Two bars at the
  bottom compete.
- Search in a bottom toolbar: `DefaultToolbarItem(kind: .search,
  placement: .bottomBar)` places the `.searchable` field among the items.

## Search

- Tab app: the search tab (above). The field sits at the bottom, where
  the thumb is.
- Single-stack app: `.searchable` on the `NavigationStack`'s content. On
  iOS 26 iPhone the field sits in the bottom toolbar.
  `.searchToolbarBehavior(.minimize)` collapses it to a button when
  search is secondary.
- Live as you type. The placeholder names the scope: "Search Notes".
- Before typing: recent searches and a few suggestions. No results:
  `ContentUnavailableView.search(text:)`.
- Scopes, suggestions, and recent searches: patterns.md, "Search with
  scopes, suggestions, and recent searches".

## Menus and context menus

- `Menu` in a toolbar for a set of related choices (Sort By, More). One
  submenu level at most, about five items each.
- `.contextMenu` on every item people act on, opened by a long press.
  Add a `preview:` when the item has more to show than its row.
- Context menus hide items that do not apply, put Delete last with
  `role: .destructive`, and keep about three groups with `Divider()`.
- A context menu never holds the only copy of an action. The same action
  lives in a swipe, the toolbar, or the detail screen.
- Icons in menus: a standard symbol per item (design-rules.md rule 65),
  or none in the whole group.
- Labels: a verb in title case, no articles ("Add Bookmark"). A toggled
  item changes its label with the state ("Pin", "Unpin").

## Not macOS

iPhone apps have no menu bar, no windows, no hover, and no keyboard
shortcuts people see. Drop: `.help` tooltips as the only explanation,
`.commands`, `.keyboardShortcut` as the main way to act, `.inspector` on
iPhone (it shows as a sheet), sidebars, and title bars. Use touch instead:
swipe, long press, a toolbar button, a menu.

## Review

The navigation fails when it has more than five tabs, a tab that runs an
action, a tab bar that disappears on push, a custom back button, a
`.toolbarBackground`, a toolbar item without a title, two prominent
items, a main action hidden in the More menu, a form pushed instead of
presented in a sheet, or an action that only a context menu reaches.

## Example

A tab root with an Add action and a detail screen with Share and More.
`Library` is your `@Observable` model.

```swift
struct LibraryTab: View {
    @Environment(Library.self) private var library
    @State private var isAdding = false

    var body: some View {
        NavigationStack {
            List(library.books) { book in
                NavigationLink(book.title, value: book.id)
            }
            .navigationTitle("Library")
            .navigationDestination(for: Book.ID.self) { id in
                BookDetail(id: id)
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Book", systemImage: "plus") { isAdding = true }
                        .accessibilityIdentifier("library.add")
                }
            }
            .sheet(isPresented: $isAdding) { BookEditor() }
        }
    }
}

struct BookDetail: View {
    let id: Book.ID

    var body: some View {
        BookPage(id: id)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: "Book title")
                }
                ToolbarSpacer(.fixed, placement: .primaryAction)
                ToolbarItem(placement: .primaryAction) {
                    Menu("More", systemImage: "ellipsis") {
                        Button("Duplicate", systemImage: "plus.square.on.square") { /* duplicate */ }
                        Button("Delete", systemImage: "trash", role: .destructive) { /* delete */ }
                    }
                    .accessibilityIdentifier("book.more")
                }
            }
    }
}
```

## Sources

- HIG: [Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars), [Navigation bars](https://developer.apple.com/design/human-interface-guidelines/navigation-bars), [Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars), [Search fields](https://developer.apple.com/design/human-interface-guidelines/search-fields), [Menus](https://developer.apple.com/design/human-interface-guidelines/menus), [Context menus](https://developer.apple.com/design/human-interface-guidelines/context-menus), [Pull-down buttons](https://developer.apple.com/design/human-interface-guidelines/pull-down-buttons)
- WWDC25-323 Build a SwiftUI app with the new design: https://developer.apple.com/videos/play/wwdc2025/323/
- WWDC25-356 Get to know the new design system: https://developer.apple.com/videos/play/wwdc2025/356/
- SwiftUI: [TabView](https://developer.apple.com/documentation/swiftui/tabview), [ToolbarSpacer](https://developer.apple.com/documentation/swiftui/toolbarspacer), [Adding a search interface](https://developer.apple.com/documentation/swiftui/adding-a-search-interface-to-your-app)
