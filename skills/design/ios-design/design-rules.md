# Design rules with sources

A checklist for reviewing an iPhone SwiftUI app on iOS 26. Each rule is
testable on a snapshot or in the code. Sources are listed at the bottom.

## Structure

1. Write the archetype, tabs, action map, and empty states before building. [petekp]
2. Use standard structures first: `TabView`, `NavigationStack`, `.toolbar`, `.searchable`, `.sheet`, `List`, `Form`. They adopt Liquid Glass automatically. [WWDC25-323]
3. Tabs for top-level places, push for drilling in, sheets for short tasks. [HIG Tab bars, HIG Modality]
4. A tab bar holds three to five tabs on iPhone. One main list with details needs no tab bar. [HIG Tab bars]
5. Tabs navigate; they never run an action. No "Add" tab. [HIG Tab bars]
6. The tab bar stays visible as people push inside a tab. Only a modal covers it. Never disable a tab; show an empty state inside it. [HIG Tab bars]
7. Each tab keeps its own navigation stack, and switching tabs keeps each one's place. [HIG Tab bars]
8. At most three levels of push in one tab. A deeper hierarchy wants a different structure (a filter, a search, a sheet). [review]

## Glass and materials

9. Glass only on the navigation and control layer: tab bar, navigation bar, toolbars, sheets, floating controls. Never on rows, cards, or document content. [HIG Materials, WWDC25-219]
10. Never glass on glass. Group neighboring custom glass in `GlassEffectContainer`. [WWDC25-323]
11. Remove custom backgrounds, borders, and dimming behind bars and sheets (`.toolbarBackground`, `.presentationBackground`). The system scroll edge effect keeps bars legible. [WWDC25-356, WWDC25-323]
12. Regular glass by default. Clear glass only over rich media (photos, video), with a dimming layer under it when the media is bright. Never mix the two. [HIG Materials]
13. Tint glass only to carry meaning, such as the one primary action. Tint the background, not the glyph. [HIG Color, WWDC25-219]
14. Nested corners are concentric: inner radius equals outer radius minus padding. `ConcentricRectangle` matches a part to its container's corners. [WWDC25-356]
15. At rest (first launch, top of the scroll) no content sits under the bars. Content scrolls under them only once people scroll. [WWDC25-356, HIG Layout]
16. Interactive glass (`.interactive()`) only on controls, never on the views inside them. [WWDC25-219]

## Tab bar and bars

17. Tab titles are short nouns. Each tab has an SF Symbol; the system draws the filled form where it fits. [HIG Tab bars]
18. A badge on a tab only for new information that needs attention, as a count. Never for promotion. [HIG Tab bars]
19. Search in a tab app is its own tab, `Tab(role: .search)`. It sits apart at the trailing end of the tab bar. [WWDC25-323]
20. Long reading or browsing screens let the tab bar shrink: `.tabBarMinimizeBehavior(.onScrollDown)`. [WWDC25-323]
21. Something people control from every tab (a playing track, a running timer) goes in `.tabViewBottomAccessory`, not a custom bar. [WWDC25-323]
22. A tab's root screen has a large title. Pushed screens and sheets use an inline title. Titles name the content, never the app. [HIG Navigation bars]
23. The back button is the system's, labeled with the previous screen. Never a custom back button or a swipe-back that is turned off. [HIG Navigation bars]
24. Few toolbar items, monochrome SF Symbols, each with a title for VoiceOver. `ToolbarSpacer(.fixed)` splits groups with different jobs. [HIG Toolbars, WWDC25-323]
25. At most one prominent action per screen, only for a completing action (Save, Send, Done). [HIG Toolbars]
26. Extra actions go in a `Menu` with the `ellipsis` symbol, trailing. The main actions never hide in it. [HIG Toolbars, WWDC26-250]

## Content, type, and color

27. The UI is a container for content. Remove decoration that does not help the content. [WWDC25-359]
28. Progressive disclosure: empty states invite the first action, filters and metadata appear when there is content. [WWDC25-359]
29. Semantic colors only. One accent. Status color always paired with an icon or a word. Light and dark follow the iPhone. Apple advises against an app-only appearance setting; add one only when the app's owner asks for it, with System as the default. [HIG Color, HIG Dark Mode]
30. iOS text styles, never fixed sizes, so Dynamic Type scales every word. Minimum 11 pt. Sizes at the default (Large) setting: [HIG Typography]

    | Style | Size / leading | Weight |
    |---|---|---|
    | Large Title | 34 / 41 | Regular |
    | Title 1, 2, 3 | 28 / 34, 22 / 28, 20 / 25 | Regular |
    | Headline | 17 / 22 | Semibold |
    | Body | 17 / 22 | Regular |
    | Callout, Subheadline | 16 / 21, 15 / 20 | Regular |
    | Footnote | 13 / 18 | Regular |
    | Caption 1, 2 | 12 / 16, 11 / 13 | Regular |

    No Ultralight, Thin, or Light weights in UI text. Custom sizes use `@ScaledMetric` or `.font(.custom(_:size:relativeTo:))`.
31. Every screen works at all twelve text sizes, up to AX5. Text wraps instead of truncating where it can, and side-by-side layouts stack at accessibility sizes. [HIG Typography, WWDC24-10074]
32. Dark mode is its own palette with more tonal separation. Check both modes. [HIG Dark Mode]
33. `Label` for icon and text. SF Symbols for icons, matched to the weight of the text next to them. [HIG SF Symbols]
34. Spacing from `Space`: 16 pt screen margins, 8 pt between related controls, 20 to 24 pt between groups. [HIG Layout]
35. Never restyle or redefine semantic colors (no `separator` as text, no label color as a background), and never copy their values: they change per release. [HIG Color]

## Touch and feedback

36. Every hit target is at least 44 x 44 pt, and neighbors never overlap their hit areas. [HIG Accessibility, HIG Buttons]
37. Swipe actions on rows: trailing for Delete and other destructive actions, leading for a toggle (Done, Pin, Unread). One to three per side. The first trailing action runs on a full swipe. [HIG Lists and tables]
38. `.contextMenu` on every actionable item, with a preview where the item has more to show. It never holds the only copy of an action. [HIG Context menus]
39. Context menus hide items that do not apply, put destructive items last in red, keep about three groups, and go at most one submenu deep. [HIG Context menus]
40. Haptics through `.sensoryFeedback`, tied to a state change, with the meaning that matches: `.success`, `.warning`, `.error`, `.selection`, `.impact`. No haptic for every tap. [HIG Playing haptics]
41. Optimistic UI with Undo, not spinners and confirmation dialogs. [HIG Feedback]
42. `.refreshable` only for content that changes outside the app. [HIG Refresh content controls]
43. Primary actions sit where a thumb reaches them: the bottom half of the screen, or the top bar's trailing spot for one action. [HIG Layout, WWDC25-356]

## Sheets and modality

44. A sheet for one short, scoped task. It has a title that names the task, Cancel on the leading side, and the confirming action on the trailing side. [HIG Sheets]
45. Detents fit the content: `.medium` for a few fields, `.large` for a form, both when people may want more. A resizable sheet shows its drag indicator. [HIG Sheets]
46. A partial sheet keeps the system's glass background, and the content behind it can stay usable with `.presentationBackgroundInteraction(.enabled(upThrough: .medium))` when people work with both. [WWDC25-356, HIG Sheets]
47. `.fullScreenCover` only for immersive or multi-step tasks. It always has a visible way out. [HIG Modality]
48. One modal at a time. A sheet never opens a sheet, an alert never opens over a confirmation dialog. [HIG Modality]
49. Swipe down to close a sheet asks first only when people would lose typed input (`.interactiveDismissDisabled` plus a discard dialog). [HIG Sheets]
50. A popover becomes a sheet on iPhone. Use a sheet on purpose, or `.presentationCompactAdaptation(.popover)` only for a small choice tied to one control. [HIG Popovers]

## Lists, forms, and search

51. `List` for rows of text, a grid (`LazyVGrid`) for many images with little text. Group big collections by time (Recent), progress (In Progress), or relation (Related). [WWDC25-359]
52. Forms use `Form` and `Section` with a header or footer, never hand-built rows. Help text goes in the section footer. [HIG Lists and tables]
53. Rows with a chevron push; rows without one act in place. Never a chevron on a row that opens a sheet. [HIG Lists and tables]
54. Reorder and multi-delete go through edit mode (`EditButton`, `.onMove`, `.onDelete`). [HIG Lists and tables]
55. Search is live as you type, with the scope in the placeholder ("Search Notes"), recent searches before typing, and `ContentUnavailableView.search(text:)` for no results. [HIG Search fields, WWDC26-292]
56. Scopes (`.searchScopes`) only when the search space has two to four clear parts. Suggestions (`.searchSuggestions`) a few at a time. [HIG Search fields]

## Keyboard

57. The keyboard type matches the field (`.keyboardType(.emailAddress)`, `.decimalPad`) and `.textContentType` lets AutoFill help. [HIG Virtual keyboards]
58. Return moves to the next field (`.submitLabel(.next)`) and the last one confirms (`.done`, `.send`). [HIG Virtual keyboards]
59. The focused field is never hidden behind the keyboard. Scroll views dismiss the keyboard on drag (`.scrollDismissesKeyboard(.interactively)`). [HIG Virtual keyboards]
60. A screen opens with the keyboard down, except a screen whose one job is typing (an add sheet, a search). [HIG Virtual keyboards]

## Principles and hierarchy

61. Review every screen against Apple's eight principles: purpose, agency, responsibility, familiarity, flexibility, simplicity, craft, delight. Each feature costs people time, attention, and trust; cut what does not earn it. [HIG Design principles, WWDC26-250]
62. Every screen answers three questions at a glance: Where am I? What can I do? Where can I go? Squint at the snapshot: the most important thing is still the most visible. [WWDC25-359]
63. Simple is not minimal. Hiding the main actions in one More menu looks clean but is harder to use. [WWDC26-250]
64. Delight is the sum of the other seven, aimed at one feeling picked in the brief. Never confetti added at the end. [WWDC26-250]
65. Use the standard symbol for a standard action: Add `plus`, Compose `square.and.pencil`, Share `square.and.arrow.up`, Delete `trash`, More `ellipsis`, Filter `line.3.horizontal.decrease`, Edit `pencil`, Copy `document.on.document`, Duplicate `plus.square.on.square`, Move `folder`, Archive `archivebox`, Close `xmark`, Back `chevron.backward`. The trash icon means delete and nothing else. Where no symbol is unambiguous, use a text label. [HIG Icons, WWDC25-356]

## Screens, safe areas, and launch

66. Content runs edge to edge; controls and text stay in the safe area. Nothing tappable in the home indicator area or under the status bar. [HIG Layout]
67. Every screen fits the iPhone SE (375 x 667 pt) without clipping and uses the room on the Pro Max (440 x 956 pt) without stretching lines of text past a comfortable width. [HIG Layout]
68. The status bar stays visible, except in a full-screen media view. [HIG Status bars]
69. Relaunch restores the tab and the navigation path (`@SceneStorage`). Save UI state only, never data. [HIG Launching]
70. No splash screen and no onboarding tour. The launch screen is plain. Teach with a contextual tip (TipKit) for a feature of three steps or fewer, at most about one tip a day. [HIG Launching, HIG Onboarding]
71. Ask for a permission at the moment of first use, after the person asks for the feature. Never at launch. [HIG Privacy]
72. A time-limited view (a toast that hides itself) is never the only way to act, an error never lives only in a toast, and every toast is announced to VoiceOver. [HIG Accessibility]
73. Progress: determinate when the length is known, and switch from a spinner to a bar never mid-task. The text says what is happening ("Importing 12 photos"), not "Loading". Offer Cancel when it is safe. [HIG Progress indicators]
74. Every destructive one-tap action (a swipe delete, a clear button) offers Undo in place. [HIG Undo and redo]

## Contrast and safety

75. Accent-colored text uses a light shade in dark mode and a deep shade in light mode, from one token (`Palette.accentText`). Text on an accent fill uses `Palette.onAccent`, never a fixed white. Check 4.5:1 contrast in both modes as the floor; aim for 7:1 for small custom text. [HIG Color, HIG Accessibility]
76. Pressed states never lower contrast. Text over user content (photos, video) sits on a dark scrim or a glass capsule. [HIG Materials]
77. Every control has an `.accessibilityIdentifier`, named `<screen>.<control>`. [BAIA template contract]

## Sources

- Apple Human Interface Guidelines, Designing for iOS: https://developer.apple.com/design/human-interface-guidelines/designing-for-ios
- HIG Tab bars, Navigation bars, Toolbars, Sheets, Modality, Popovers, Materials, Color, Dark Mode, Typography, SF Symbols, Icons, Layout, Lists and tables, Search fields, Context menus, Buttons, Playing haptics, Feedback, Refresh content controls, Virtual keyboards, Status bars, Launching, Onboarding, Privacy, Accessibility, Progress indicators, Undo and redo: https://developer.apple.com/design/human-interface-guidelines
- HIG Design principles (June 2026): https://developer.apple.com/design/human-interface-guidelines/design-principles
- WWDC25-219 Meet Liquid Glass: https://developer.apple.com/videos/play/wwdc2025/219/
- WWDC25-356 Get to know the new design system: https://developer.apple.com/videos/play/wwdc2025/356/
- WWDC25-323 Build a SwiftUI app with the new design: https://developer.apple.com/videos/play/wwdc2025/323/
- WWDC25-359 Design foundations from idea to interface: https://developer.apple.com/videos/play/wwdc2025/359/
- WWDC24-10074 Get started with Dynamic Type: https://developer.apple.com/videos/play/wwdc2024/10074/
- WWDC26-250 Principles of great design: https://developer.apple.com/videos/play/wwdc2026/250/
- WWDC26-292 Design intuitive search experiences: https://developer.apple.com/videos/play/wwdc2026/292/
- petekp/agent-skills, ehmo/platform-design-skills (GitHub)
