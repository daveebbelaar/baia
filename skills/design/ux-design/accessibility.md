# Accessibility audit

How to check step 7 of [SKILL.md](SKILL.md) on a running build, and the
SwiftUI modifiers that fix what it finds. Standard controls do most of this
on their own. Custom controls need the work.

## Contents

- Run the audit
- Identifiers
- VoiceOver
- Custom controls
- Color and contrast
- Motion and transparency
- Dynamic Type

## Run the audit

1. Add an audit test in `UITests/` that opens each new screen and calls
   `performAccessibilityAudit()`. It fails on missing labels, small hit
   areas, low contrast, and text that does not scale:

   ```swift
   import XCTest

   final class AccessibilityTests: XCTestCase {
       @MainActor
       func testEveryScreenPassesTheAudit() throws {
           let app = XCUIApplication.launched(seed: true)
           try app.performAccessibilityAudit()

           app.control("items.add").tapWhenReady()
           try app.performAccessibilityAudit()
       }
   }
   ```

   Run it with `tools/test.sh`. A known false alarm can be skipped in the
   audit's closure (return `true` for that issue), with a comment saying
   why.
2. Snap the largest text size: `xcrun simctl ui "$(tools/sim.sh --udid)"
   content_size accessibility-extra-extra-extra-large`, then
   `SNAP_DIR=/tmp/<App>-shots-ax5 tools/snap.sh`. Set it back to `large`
   after. Open the PNGs with the Read tool.
3. Snap with Increase Contrast: `xcrun simctl ui "$(tools/sim.sh --udid)"
   increase_contrast enabled`, snap to another `SNAP_DIR`, then
   `disabled`.
4. Open Accessibility Inspector (`open -a "Accessibility Inspector"`, it
   ships with Xcode), pick the Simulator as the target, and point at each
   new control. It shows the label, value, traits, and identifier
   VoiceOver and UI tests see.
5. VoiceOver does not run in the Simulator. Before a release, run the flow
   on an iPhone with VoiceOver on (triple-click the side button once it is
   set as the Accessibility Shortcut), listening.
6. Reduce Motion lives in the Simulator's Settings app: Accessibility >
   Motion. Run the flow once with it on.

Done when the audit test passes, the AX5 and Increase Contrast snapshots
show no clipped or unreadable text, and every new control shows a label
and an identifier in Accessibility Inspector.

## Identifiers

Every control has an `.accessibilityIdentifier`, named
`<screen>.<control>`: `items.add`, `editor.title`, `settings.accent`.
Rows add the item: `item.\(item.title)`. Tabs are `tab.<name>`. UI tests
find controls with `app.control("items.add")`, and agents driving the
Simulator use the same names. The identifier never changes when the
visible words change, and VoiceOver never reads it.

## VoiceOver

- The label matches the words on screen. An icon-only button keeps its
  title as the label; Voice Control lets people say it.
- A row reads as one element, with its actions in the VoiceOver rotor.
- Decorative images stay silent.

```swift
Button("New Task", systemImage: "plus", action: addTask)
    .labelStyle(.iconOnly)          // VoiceOver still reads "New Task"
    .accessibilityIdentifier("items.add")

HStack { /* checkbox, title, due date */ }
    .accessibilityElement(children: .combine)
    .accessibilityAction(named: "Complete") { complete(item) }

Image("hero").accessibilityHidden(true)
```

- Section titles are headings, so VoiceOver can jump between them:
  `.accessibilityAddTraits(.isHeader)`.
- When content changes without a tap (a sync finishes, a filter empties
  the list, a toast appears), post an announcement:
  `AccessibilityNotification.Announcement("No tasks left").post()`.
- A chart gets a one-line summary as its label ("Spending rose 12% in
  October").
- A swipe action also exists as an accessibility action, which `List`
  swipe actions give for free. A custom gesture needs
  `.accessibilityAction(named:)`.
- No view that hides itself on a timer is the only way to act. An Undo
  toast stays long enough to reach, and its action also lives in the
  undo manager.

## Custom controls

Every custom control answers four questions for VoiceOver (WWDC26-220):
what it is (label), what it is set to (value), what people can do
(actions), and what changed (feedback). A control that only works with a
drag also offers actions, so Switch Control and Voice Control reach it.

```swift
struct VolumeDial: View {
    @Binding var level: Double            // 0...1
    @State private var lastAnnounced = Date.distantPast

    var body: some View {
        Circle()
            .trim(from: 0, to: level)
            .stroke(.tint, lineWidth: 6)
            .frame(width: Space.hitTarget, height: Space.hitTarget)
            .contentShape(.circle)
            .gesture(DragGesture().onChanged { drag in
                level = min(1, max(0, level - drag.translation.height / 400))
                announce()
            })
            .accessibilityElement()
            .accessibilityLabel("Volume")
            .accessibilityValue(level.formatted(.percent.precision(.fractionLength(0))))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: level = min(1, level + 0.1)
                case .decrement: level = max(0, level - 0.1)
                @unknown default: break
                }
            }
            .accessibilityAction(named: "Mute") { level = 0 }
            .accessibilityIdentifier("player.volume")
    }

    /// During a drag, speak the value at most every 0.3 s.
    private func announce() {
        guard Date.now.timeIntervalSince(lastAnnounced) >= 0.3 else { return }
        lastAnnounced = .now
        AccessibilityNotification.Announcement(level.formatted(.percent.precision(.fractionLength(0)))).post()
    }
}
```

A two-axis control (a color square, a position pad) gets four named
actions, "Move Up", "Move Down", "Move Left", "Move Right", with a fixed
step that stops at the edges.

## Color and contrast

- Status color always comes with an icon or a word.
- Body text contrast is at least 4.5 to 1 against its background, in light
  and dark mode. Aim for 7 to 1 for small text in custom colors.
- Honor Differentiate Without Color and Increase Contrast in custom views.

```swift
@Environment(\.accessibilityDifferentiateWithoutColor) private var noColorOnly
@Environment(\.colorSchemeContrast) private var contrast

Image(systemName: noColorOnly ? "exclamationmark.circle.fill" : "circle.fill")
    .foregroundStyle(.red)
```

## Motion and transparency

Replace slides, springs, and parallax with a fade when Reduce Motion is on.
Never animate a blur or a change in depth (scale toward the viewer) under
Reduce Motion, and make springs tighter. Never make people wait for an
animation: it can be interrupted. Give custom glass a solid fallback when
Reduce Transparency is on.

```swift
@Environment(\.accessibilityReduceMotion) private var reduceMotion
@Environment(\.accessibilityReduceTransparency) private var reduceTransparency

.transition(reduceMotion ? .opacity : .move(edge: .trailing))
.background(reduceTransparency ? AnyShapeStyle(.background) : AnyShapeStyle(.regularMaterial))
```

## Dynamic Type

iPhone text scales through twelve sizes: seven standard ones and five
accessibility sizes, up to AX5. Body text is 17 pt at the default size.

- Use text styles (`.body`, `.headline`, `.caption`), never
  `.system(size:)`. A custom font uses `.custom(_:size:relativeTo:)`.
- Custom sizes that sit next to text (an icon, a row height, a padding
  around text) use `@ScaledMetric(relativeTo:)`.
- Text wraps instead of truncating. `.lineLimit(1)` only where one line is
  part of the design (a tab title), and then the full text is one tap away.
- Side-by-side layouts stack at accessibility sizes:
  `dynamicTypeSize.isAccessibilitySize` switches an `HStack` to a
  `VStack` (ios-design patterns.md, "Layout that follows the text size").
- A screen may cap one element that cannot grow, such as a big number in
  a widget-like header, with `.dynamicTypeSize(...DynamicTypeSize.accessibility2)`.
  Never cap the whole app.

```swift
@ScaledMetric(relativeTo: .body) private var avatarSize = 32.0

Image(systemName: "person.crop.circle")
    .resizable()
    .frame(width: avatarSize, height: avatarSize)
```
