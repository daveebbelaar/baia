# Kit parts in SwiftUI

Code for each step of [SKILL.md](SKILL.md). It typechecks against the iOS
26 SDK with Swift 6 and main-actor default isolation (the `new-ios-app`
template). `Color(hex:)` and `Color(light:dark:)` come from the template's
`App/UI/Theme.swift`, `Space` from `App/UI/Grid.swift`. Rename `Kit`
types freely; keep the layers.

## Contents

- Tokens
- Type
- Part states
- Buttons
- Checkbox as a Toggle
- Fields
- List rows
- Cards
- Icons
- Tab bar
- Custom header
- Gallery

## Tokens

```swift
import SwiftUI

/// Layer 1: raw colors as hex. Only this file reads KitPalette.
enum KitPalette {
    static let gray50: UInt32 = 0xF9FBFC
    static let gray100: UInt32 = 0xEEF1F4
    static let gray800: UInt32 = 0x2C2D31
    static let gray900: UInt32 = 0x202020
    static let blue100: UInt32 = 0xDFEDFA
    static let blue600: UInt32 = 0x287ABC
    static let blue900: UInt32 = 0x16324A
    static let night: UInt32 = 0x1E1F22
    static let snow: UInt32 = 0xF2F2F2
}

/// Layer 2: meaning, with a light and a dark value. Parts read only this.
enum Ink {
    static let text = Color(light: KitPalette.gray900, dark: KitPalette.snow)
    static let surface = Color(light: KitPalette.gray50, dark: KitPalette.night)
    static let accent = Color(hex: KitPalette.blue600)
    static let onAccent = Color.white
    static let selection = Color(light: KitPalette.blue100, dark: KitPalette.blue900)
    static let divider = Color(light: KitPalette.gray100, dark: KitPalette.gray800)
}

/// Layer 3: scales.
enum Metric {
    static let rowHeight: CGFloat = 52
    static let controlHeight: CGFloat = 48
    static let inset: CGFloat = 16
    static let radius: CGFloat = 12
}

enum KitMotion {
    static let press = Animation.spring(duration: 0.25, bounce: 0.2)
    static let check = Animation.snappy(duration: 0.2)
}
```

`Ink.onAccent` is white only because blue600 is dark enough. For a light
accent, use dark ink and check 4.5:1 contrast in both modes.

## Type

Each role has a size at the default text size and the text style it
scales with. `@ScaledMetric` grows the size with Dynamic Type, so a
measured 17 pt body reads 17 pt by default and larger at AX5.

```swift
enum KitType {
    case title, body, label, labelStrong, meta

    /// The size at the default text size.
    var size: CGFloat {
        switch self {
        case .title: 28
        case .body, .label, .labelStrong: 17
        case .meta: 13
        }
    }

    /// The text style the size scales with.
    var style: Font.TextStyle {
        switch self {
        case .title: .title
        case .body, .label, .labelStrong: .body
        case .meta: .footnote
        }
    }

    var weight: Font.Weight {
        switch self {
        case .title: .bold
        case .labelStrong: .semibold
        default: .regular
        }
    }
}

private struct KitTypeModifier: ViewModifier {
    let type: KitType
    @ScaledMetric private var size: CGFloat

    init(_ type: KitType) {
        self.type = type
        _size = ScaledMetric(wrappedValue: type.size, relativeTo: type.style)
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: type.weight))
    }
}

extension View {
    func kitType(_ type: KitType) -> some View { modifier(KitTypeModifier(type)) }
}
```

A bundled font scales on its own: `.custom("Inter-Medium", size: 17,
relativeTo: .body)`.

## Part states

Every part computes one state. The gallery forces it, so pressed shows up
in a snapshot. iPhone has no hover state.

```swift
enum PartState: String, CaseIterable {
    case rest, pressed, selected, focused, disabled
}

extension EnvironmentValues {
    @Entry var forcedPartState: PartState?
}
```

## Buttons

A real `Button` with a `ButtonStyle`: VoiceOver, Voice Control, and the
pressed state work.

```swift
struct KitButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, ghost }
    var kind: Kind = .primary

    func makeBody(configuration: Configuration) -> some View {
        KitButtonBody(configuration: configuration, kind: kind)
    }
}

extension ButtonStyle where Self == KitButtonStyle {
    static func kit(_ kind: KitButtonStyle.Kind = .primary) -> KitButtonStyle { KitButtonStyle(kind: kind) }
}

private struct KitButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let kind: KitButtonStyle.Kind
    @Environment(\.forcedPartState) private var forced
    @Environment(\.isEnabled) private var isEnabled

    private var state: PartState {
        forced ?? (!isEnabled ? .disabled : configuration.isPressed ? .pressed : .rest)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Metric.radius, style: .continuous)
        configuration.label
            .kitType(.labelStrong)
            .padding(.horizontal, Metric.inset)
            .frame(minHeight: Metric.controlHeight)
            .foregroundStyle(kind == .primary ? Ink.onAccent : Ink.text)
            .background(shape.fill(fill))
            .opacity(state == .disabled ? 0.4 : 1)
            .scaleEffect(state == .pressed ? 0.97 : 1)
            .animation(KitMotion.press, value: state)
            .contentShape(shape)
    }

    private var fill: Color {
        switch kind {
        case .primary: Ink.accent.opacity(state == .pressed ? 0.8 : 1)
        case .secondary: Ink.selection.opacity(state == .pressed ? 1 : 0.6)
        case .ghost: state == .pressed ? Ink.selection : .clear
        }
    }
}
```

Use it: `Button("Add Task", action: add).buttonStyle(.kit())`.

## Checkbox as a Toggle

A custom check is a `ToggleStyle`, so it stays a real toggle. The circle
draws at 24 pt; the hit area is 44.

```swift
struct RoundCheckboxStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: Space.md) {
                ZStack {
                    Circle().strokeBorder(Ink.text.opacity(0.4), lineWidth: 1.5)
                    if configuration.isOn {
                        Circle().fill(Ink.accent)
                        Image(systemName: "checkmark")
                            .font(.caption.bold())
                            .foregroundStyle(Ink.onAccent)
                    }
                }
                .frame(width: 24, height: 24)
                .frame(minWidth: Space.hitTarget, minHeight: Space.hitTarget)
                configuration.label
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .animation(KitMotion.check, value: configuration.isOn)
        .sensoryFeedback(.success, trigger: configuration.isOn) { _, on in on }
        .accessibilityValue(configuration.isOn ? "Done" : "Not done")
    }
}
```

## Fields

`TextFieldStyle` cannot be written outside Apple's code, so style a field
with a modifier.

```swift
struct KitField: ViewModifier {
    @FocusState private var focused: Bool

    func body(content: Content) -> some View {
        content
            .kitType(.body)
            .focused($focused)
            .padding(.horizontal, Space.md)
            .frame(minHeight: Metric.controlHeight)
            .background(RoundedRectangle(cornerRadius: Metric.radius).fill(Ink.selection.opacity(0.4)))
            .overlay(RoundedRectangle(cornerRadius: Metric.radius)
                .strokeBorder(focused ? Ink.accent : .clear, lineWidth: 1.5))
    }
}
```

Use it: `TextField("Task name", text: $name).modifier(KitField())`.

## List rows

Rows draw their own divider, inset to where the text starts. Inside a
`List`, add `.listRowSeparator(.hidden)` and
`.listRowInsets(EdgeInsets(top: 0, leading: Metric.inset, bottom: 0, trailing: Metric.inset))`
so the system does not draw a second one. Keep `List` for long lists: it
gives swipe actions, edit mode, and fast scrolling.

```swift
struct KitListRow: View {
    let title: String
    @Binding var done: Bool

    var body: some View {
        Toggle(isOn: $done) { Text(title).kitType(.body).foregroundStyle(Ink.text) }
            .toggleStyle(RoundCheckboxStyle())
            .frame(maxWidth: .infinity, minHeight: Metric.rowHeight, alignment: .leading)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(Ink.divider)
                    .frame(height: 1)
                    .padding(.leading, Space.hitTarget + Space.md)
            }
    }
}
```

## Cards

A card people tap is a `Button` with a card style, so it presses like a
control and VoiceOver reads it as one.

```swift
struct KitCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(Space.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Ink.surface, in: .rect(cornerRadius: Metric.radius, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(KitMotion.press, value: configuration.isPressed)
    }
}
```

## Icons

Views name a `KitIcon`. The set maps each name to an SF Symbol or to a
drawn shape, in one place.

```swift
enum KitIcon {
    case inbox, today, search, custom(KitGlyph)

    var symbol: String? {
        switch self {
        case .inbox: "tray"
        case .today: "calendar"
        case .search: "magnifyingglass"
        case .custom: nil
        }
    }
}

struct KitIconView: View {
    let icon: KitIcon
    var size: CGFloat = 20
    var filled = false

    var body: some View {
        Group {
            if case .custom(let glyph) = icon {
                glyph.stroke(style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            } else if let name = icon.symbol {
                Image(systemName: filled ? name + ".fill" : name).font(.system(size: size, weight: .regular))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)  // the control around it carries the label
    }
}

/// An icon of your own: an SVG path from a 24 x 24 box, scaled to any size.
/// This one is a tray: copy the numbers from the SVG's `d` attribute.
struct KitGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 3, y: 13))
        path.addLine(to: CGPoint(x: 8, y: 13))
        path.addLine(to: CGPoint(x: 10, y: 16))
        path.addLine(to: CGPoint(x: 14, y: 16))
        path.addLine(to: CGPoint(x: 16, y: 13))
        path.addLine(to: CGPoint(x: 21, y: 13))
        path.addRoundedRect(in: CGRect(x: 3, y: 5, width: 18, height: 14), cornerSize: CGSize(width: 3, height: 3))
        return path.applying(CGAffineTransform(scaleX: rect.width / 24, y: rect.height / 24))
    }
}
```

Use `.custom(KitGlyph())` for a drawn icon. A set of drawn icons is one
`Shape` per icon, all on the same 24 x 24 box and stroke weight. Icons
next to text scale with it: size them with `@ScaledMetric`.

## Tab bar

Only when the brand needs its own (SKILL.md step 6). `TabView` stays, so
each tab keeps its navigation stack; the system bar hides inside each tab
and the kit's bar sits in the bottom safe area.

```swift
enum KitTab: String, CaseIterable, Identifiable {
    case inbox, today, search
    var id: Self { self }
    var title: String { rawValue.capitalized }
    var icon: KitIcon {
        switch self {
        case .inbox: .inbox
        case .today: .today
        case .search: .search
        }
    }
}

struct KitTabBar: View {
    @Binding var selection: KitTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(KitTab.allCases) { tab in
                Button { selection = tab } label: {
                    VStack(spacing: Space.xs) {
                        KitIconView(icon: tab.icon, size: 24, filled: tab == selection)
                        Text(tab.title).kitType(.meta)
                    }
                    .foregroundStyle(tab == selection ? Ink.accent : Ink.text.opacity(0.6))
                    .frame(maxWidth: .infinity, minHeight: Space.hitTarget)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == selection ? .isSelected : [])
                .accessibilityIdentifier("tab.\(tab.rawValue)")
            }
        }
        .padding(.top, Space.sm)
        .background(Ink.surface)
        .sensoryFeedback(.selection, trigger: selection)
    }
}

struct KitTabsRoot: View {
    @State private var tab = KitTab.inbox

    var body: some View {
        TabView(selection: $tab) {
            ForEach(KitTab.allCases) { tab in
                Tab(tab.title, systemImage: tab.icon.symbol ?? "circle", value: tab) {
                    NavigationStack { TabRoot(tab: tab) }
                        .toolbar(.hidden, for: .tabBar)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            KitTabBar(selection: $tab)
        }
    }
}
```

`Ink.surface` behind the bar runs into the home indicator area on its own,
because a background extends under the safe area. The buttons stay above
it.

## Custom header

```swift
NavigationStack {
    ScrollView { InboxList() }
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .top, spacing: 0) {
            Text("Inbox")
                .kitType(.title)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Space.margin)
                .padding(.vertical, Space.sm)
                .background(Ink.surface)
                .accessibilityAddTraits(.isHeader)
        }
}
```

## Gallery

Every part in every state, light and dark. The app shows it instead of
its tabs when launched with `-APP_KIT_GALLERY <family>`; SnapshotTests
gets one screen per family (SKILL.md step 7).

```swift
struct KitGallery: View {
    /// `-APP_KIT_GALLERY buttons` shows one family; `all` shows every family.
    static let family = UserDefaults.standard.string(forKey: "APP_KIT_GALLERY")
    @State private var done = false
    @State private var name = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.section) {
                if show("buttons") {
                    part("Primary") { Button("Add Task") {}.buttonStyle(.kit()) }
                    part("Secondary") { Button("Plan Week") {}.buttonStyle(.kit(.secondary)) }
                    part("Ghost") { Button("Cancel") {}.buttonStyle(.kit(.ghost)) }
                }
                if show("rows") {
                    KitListRow(title: "Write the launch post", done: $done)
                    KitListRow(title: "Call mom", done: .constant(true))
                    TextField("Task name", text: $name).modifier(KitField())
                }
            }
            .padding(Space.margin)
        }
        .background(Ink.surface)
    }

    private func show(_ name: String) -> Bool { Self.family == "all" || Self.family == name }

    private func part(_ name: String, @ViewBuilder content: @escaping () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            Text(name).kitType(.labelStrong)
            ForEach(PartState.allCases, id: \.self) { state in
                HStack(spacing: Space.md) {
                    Text(state.rawValue).kitType(.meta).frame(width: 72, alignment: .leading)
                    content()
                        .environment(\.forcedPartState, state)
                        .disabled(state == .disabled)
                }
            }
        }
    }
}
```

In `<App>App.swift`, keep `.themed()` and `.preferredColorScheme` on the
root by wrapping both views in a `Group`:

```swift
WindowGroup {
    Group {
        if KitGallery.family != nil { KitGallery() } else { ContentView() }
    }
    .themed()
    .preferredColorScheme(AppConfig.colorScheme)
}
```
