# Integration recipes

Short, working shapes. The timer, audio, and HealthKit recipes come from
Tabata, a shipped interval timer. Replace `com.you.app`, `yourapp`, and
`<App>` with the app's own names.

## Contents

- Local notifications
- App delegate for notification taps
- Widget extension target
- Widget with shared data
- Live Activity
- App Intents and App Shortcuts
- Control Center control
- Spotlight
- HealthKit
- Haptics
- Background refresh
- Timer that survives backgrounding
- Audio session for spoken cues
- Photos and camera
- Share sheet
- Deep links
- SwiftData with CloudKit
- StoreKit 2
- Push notifications
- Privacy manifest

## Local notifications

No Info.plist key. The user approves once.

```swift
import UserNotifications

let center = UNUserNotificationCenter.current()
let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])

let content = UNMutableNotificationContent()
content.title = "Rest"
content.body = "Interval 3 of 8."
content.sound = .default
let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 40, repeats: false)
try await center.add(UNNotificationRequest(identifier: "phase-3", content: content, trigger: trigger))

// Daily at 08:00
let daily = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 8, minute: 0), repeats: true)
```

- iOS keeps the 64 soonest pending requests per app. Schedule a window
  and refill it on `scenePhase == .active`.
- A repeating time-interval trigger must be at least 60 seconds.
- Reuse identifiers (`phase-3`). Adding a request with the same id
  replaces the old one, and `removePendingNotificationRequests(withIdentifiers:)`
  cancels it.
- Clear stale ones when the app returns:
  `center.removeAllDeliveredNotifications()`.
- `content.interruptionLevel = .timeSensitive` breaks through Focus. It
  needs the `com.apple.developer.usernotifications.time-sensitive`
  entitlement.

## App delegate for notification taps

Without a delegate, iOS shows nothing while the app is open, and a tap
only opens the app. Set the delegate at launch so a tap from a cold start
still arrives.

```swift
@main struct MyApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    var body: some Scene { WindowGroup { RootView() } }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        let id = response.notification.request.identifier
        await MainActor.run { Router.shared.open(notification: id) }
    }
}
```

## Widget extension target

Widgets, Live Activities, and controls all live in one WidgetKit
extension. In `project.yml`:

```yaml
targets:
  <App>:
    dependencies:
      - target: <App>Widgets            # embeds the extension in the app
    entitlements:
      path: App/App.entitlements
      properties:
        com.apple.security.application-groups: [group.com.you.app]
    info:
      path: App/Info.plist
      properties:
        NSSupportsLiveActivities: true

  <App>Widgets:
    type: app-extension
    platform: iOS
    sources:
      - Widgets
      - App/Shared                      # code both targets run
    info:
      path: Widgets/Info.plist
      properties:
        CFBundleDisplayName: <App>
        NSExtension:
          NSExtensionPointIdentifier: com.apple.widgetkit-extension
    entitlements:
      path: Widgets/Widgets.entitlements
      properties:
        com.apple.security.application-groups: [group.com.you.app]
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.you.app.widgets
```

One `@main` bundle lists everything the extension shows:

```swift
import WidgetKit
import SwiftUI

@main struct AppWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        TimerLiveActivity()
        StartControl()
    }
}
```

## Widget with shared data

The app writes, the widget reads, through the App Group. Small values go
in shared `UserDefaults`:

```swift
nonisolated enum Shared {
    static var defaults: UserDefaults { UserDefaults(suiteName: "group.com.you.app")! }
    static func leftToday() -> Int { defaults.integer(forKey: "leftToday") }
}
// App side, after a change:
Shared.defaults.set(left, forKey: "leftToday")
WidgetCenter.shared.reloadAllTimelines()
```

A SwiftData store both targets open goes in the group container. Decide
this before the first release: moving a store later leaves existing data
behind at the old path.

```swift
let config = ModelConfiguration(groupContainer: .identifier("group.com.you.app"))
let container = try ModelContainer(for: Item.self, configurations: config)
```

The widget itself. The provider and entry run outside the main actor, so
they are `nonisolated`:

```swift
nonisolated struct TodayEntry: TimelineEntry {
    let date: Date
    let left: Int
}

nonisolated struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry { TodayEntry(date: .now, left: 3) }
    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        completion(TodayEntry(date: .now, left: Shared.leftToday()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        let entry = TodayEntry(date: .now, left: Shared.leftToday())
        completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(30 * 60))))
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Today", provider: TodayProvider()) { entry in
            VStack(alignment: .leading) {
                Text("\(entry.left)").font(.largeTitle.bold())
                Text("left today").foregroundStyle(.secondary)
            }
            .containerBackground(.fill.tertiary, for: .widget)
            .widgetURL(URL(string: "yourapp://tab/today"))
        }
        .configurationDisplayName("Today")
        .description("Tasks left today.")
        .supportedFamilies([.systemSmall, .accessoryRectangular])
    }
}

#Preview(as: .systemSmall) { TodayWidget() } timeline: { TodayEntry(date: .now, left: 3) }
```

An interactive widget uses `Button(intent: ToggleDone(id: ...))`. That
intent's file goes in both targets.

## Live Activity

`NSSupportsLiveActivities: true` in the app's Info.plist. The attributes
file goes in both targets.

```swift
import ActivityKit

nonisolated struct TimerAttributes: ActivityAttributes {
    nonisolated struct ContentState: Codable, Hashable {
        var phase: String
        var startsAt: Date
        var endsAt: Date
    }
    var name: String
}

// App: start, update, end
guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
let state = TimerAttributes.ContentState(phase: "Work", startsAt: .now, endsAt: .now + 40)
let activity = try Activity.request(attributes: TimerAttributes(name: "Tabata"),
                                    content: ActivityContent(state: state, staleDate: nil))
await activity.update(ActivityContent(state: next, staleDate: nil))
await activity.end(nil, dismissalPolicy: .immediate)
```

The view, in the widget extension:

```swift
struct TimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerAttributes.self) { context in
            HStack {
                Text(context.state.phase).font(.headline)
                Spacer()
                Text(timerInterval: context.state.startsAt...context.state.endsAt, countsDown: true)
                    .monospacedDigit()
            }
            .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Text(context.state.phase) }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: context.state.startsAt...context.state.endsAt, countsDown: true)
                }
            } compactLeading: {
                Image(systemName: "timer")
            } compactTrailing: {
                Text(timerInterval: context.state.startsAt...context.state.endsAt, countsDown: true)
                    .frame(width: 44).monospacedDigit()
            } minimal: {
                Image(systemName: "timer")
            }
        }
    }
}
```

- `startsAt...endsAt` traps when `endsAt` is earlier than `startsAt`.
  Build the state so the range is always valid.
- The app is suspended in the background, so it cannot update the
  activity at each phase. Put the next boundary in the state and let
  `Text(timerInterval:)` count. Update when the app is back, or from a
  server with push.
- End every activity when the session ends, and end leftovers at launch
  (`Activity<TimerAttributes>.activities`).

## App Intents and App Shortcuts

App Intents need an Xcode build, which extracts their metadata.
`tools/build.sh` does that.

```swift
import AppIntents

struct StartTimer: AppIntent {
    static let title: LocalizedStringResource = "Start Timer"
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        AppModel.shared.run(.start)
        return .result(dialog: "Timer started.")
    }
}

struct TimerShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartTimer(),
                    phrases: ["Start a timer in \(.applicationName)"],
                    shortTitle: "Start Timer",
                    systemImageName: "timer")
    }
}
```

- Every phrase contains `\(.applicationName)`.
- App Shortcuts appear in Shortcuts, Spotlight, and Siri with no setup, and
  people can put them on the Action button.
- Test in the simulator's Shortcuts app. Test the spoken phrase on a
  device.

## Control Center control

Lives in the widget extension and runs an App Intent, so the intent's file
goes in both targets.

```swift
struct StartControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.you.app.start") {
            ControlWidgetButton(action: StartTimer()) {
                Label("Start Timer", systemImage: "timer")
            }
        }
    }
}
```

## Spotlight

```swift
import CoreSpotlight
import UniformTypeIdentifiers

let attributes = CSSearchableItemAttributeSet(contentType: .text)
attributes.title = note.title
attributes.contentDescription = note.preview
let item = CSSearchableItem(uniqueIdentifier: note.uid.uuidString,
                            domainIdentifier: "notes", attributeSet: attributes)
try await CSSearchableIndex.default().indexSearchableItems([item])
```

Open the tapped result:

```swift
.onContinueUserActivity(CSSearchableItemActionType) { activity in
    if let id = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String {
        router.open(noteID: id)
    }
}
```

Remove an item when its note is deleted:
`deleteSearchableItems(withIdentifiers:)`.

## HealthKit

`project.yml`: the entitlement `com.apple.developer.healthkit: true`,
`NSHealthShareUsageDescription` (reading), and
`NSHealthUpdateUsageDescription` (writing). Nothing else.

```swift
import HealthKit

let health = HKHealthStore()
guard HKHealthStore.isHealthDataAvailable() else { return }
try await health.requestAuthorization(
    toShare: [HKObjectType.workoutType(), HKQuantityType(.activeEnergyBurned)],
    read: [HKQuantityType(.bodyMass)])

// Latest weight. nil means no data or no read permission; you cannot tell which.
let query = HKSampleQueryDescriptor(
    predicates: [.quantitySample(type: HKQuantityType(.bodyMass))],
    sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)], limit: 1)
let kg = try await query.result(for: health).first?.quantity.doubleValue(for: .gramUnit(with: .kilo))
```

Save a finished workout with `HKWorkoutBuilder`. The
`HKWorkout(activityType:start:end:...)` initializer is deprecated.

```swift
let syncID = "com.you.app.\(session.id.uuidString)"

// A save that finished before a crash shows up here instead of saving twice.
let existing = HKSampleQueryDescriptor(
    predicates: [.workout(HKQuery.predicateForObjects(
        withMetadataKey: HKMetadataKeySyncIdentifier, allowedValues: [syncID]))],
    sortDescriptors: [], limit: 1)
if try await existing.result(for: health).first != nil { return }

let configuration = HKWorkoutConfiguration()
configuration.activityType = .highIntensityIntervalTraining
configuration.locationType = .indoor
let builder = HKWorkoutBuilder(healthStore: health, configuration: configuration, device: .local())
try await builder.beginCollection(at: session.start)
try await builder.addMetadata([
    HKMetadataKeySyncIdentifier: syncID,
    HKMetadataKeySyncVersion: 1,
    HKMetadataKeyIndoorWorkout: true,
])
try await builder.endCollection(at: session.end)
_ = try await builder.finishWorkout()
```

Gotchas from Tabata:

- The permission sheet appears once per set of types. After that, people
  change access in the Health app or Settings, and the app is not told.
- Queries fail while the phone is locked, even though saves work. Check
  `UIApplication.shared.isProtectedDataAvailable` before a query.
- `HKMetadataKeySyncIdentifier` plus `HKMetadataKeySyncVersion` stops
  duplicates. Saving a higher version replaces the older workout.
- Custom metadata keys must not start with `HK`. The Health app hides
  them, but they survive and let the app rebuild its records from Health.
- Keep the app's own records as the source of truth. Mark each Health save
  pending, saved, or failed, and retry pending saves on launch and on
  `.active`.
- Active energy excludes resting energy. Save the net value, and save no
  energy at all when body mass is unknown. App Review forbids writing
  inaccurate data.
- Never store data read from Health in iCloud.

## Haptics

```swift
// In a view: fires when the trigger value changes.
.sensoryFeedback(.success, trigger: savedCount)

// From model code, for example at each phase change.
UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
```

The simulator plays no haptics. Check on a device.

## Background refresh

```yaml
info:
  properties:
    UIBackgroundModes: [fetch]
    BGTaskSchedulerPermittedIdentifiers: [com.you.app.refresh]
```

```swift
import BackgroundTasks

WindowGroup { RootView() }
    .backgroundTask(.appRefresh("com.you.app.refresh")) {
        await Refresher.run()
        scheduleRefresh()                 // ask for the next one
    }

func scheduleRefresh() {
    let request = BGAppRefreshTaskRequest(identifier: "com.you.app.refresh")
    request.earliestBeginDate = .now.addingTimeInterval(4 * 3600)
    try? BGTaskScheduler.shared.submit(request)
}
```

Call `scheduleRefresh()` on `.background`. iOS picks the real time from
the person's usage, and may not run it at all. Never build a feature that
needs it to run on time. Test on a device.

## Timer that survives backgrounding

Compute elapsed time from a clock. Never add up ticks.

```swift
struct Checkpoint: Codable {
    var elapsed: Duration
    var savedAt: Date
    var wasRunning: Bool
}

@Observable final class IntervalTimer {
    private var banked: Duration = .zero               // time from earlier runs
    private var runningSince: ContinuousClock.Instant?

    var elapsed: Duration { banked + (runningSince.map { ContinuousClock.now - $0 } ?? .zero) }
    var isRunning: Bool { runningSince != nil }

    func start() { runningSince = ContinuousClock.now }
    func pause() { banked = elapsed; runningSince = nil }

    // Checkpoint on phase change, pause, and .background.
    func checkpoint() -> Checkpoint { Checkpoint(elapsed: elapsed, savedAt: .now, wasRunning: isRunning) }
}
```

Redraw with `TimelineView(.periodic(from: .now, by: 0.1))` and read
`elapsed` inside it. `ContinuousClock` instants do not survive a relaunch,
so the checkpoint stores a `Date`. On relaunch, Tabata restores paused,
adds `Date.now - savedAt` only when it was running, and caps it: gone
longer than the time left plus 10 minutes means the session ends at the
last checkpoint, marked recovered.

## Audio session for spoken cues

From Tabata's `CoachVoice`: lower the user's music while a cue plays, then
give it back.

```swift
import AVFoundation

func activate() throws {
    let session = AVAudioSession.sharedInstance()
    try session.setCategory(.playback, mode: .voicePrompt, options: [.duckOthers])
    try session.setActive(true)
}

func deactivate() {
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
}
```

- `.playback` plays with the silent switch on. Use `.ambient` for sounds
  that should respect it.
- Hold the session open about 1.5 seconds after a clip ends. Cues that
  follow each other closely (a countdown, then "Rest") then share one dip,
  instead of the music dropping and recovering between them.
- `notifyOthersOnDeactivation` brings the music back to full volume.
- Watch `AVAudioSession.interruptionNotification`. On `.began` (a call, an
  alarm), pause the session.
- Delegate callbacks (`AVAudioPlayerDelegate`, `AVSpeechSynthesizerDelegate`)
  are `nonisolated` methods that hop back with `Task { @MainActor in ... }`.
- To speak while the app is in the background, add
  `UIBackgroundModes: [audio]` and keep the session active. Only for an app
  whose job is audible audio.

## Photos and camera

`PhotosPicker` runs outside the app and needs no permission.

```swift
import PhotosUI

@State private var pick: PhotosPickerItem?

PhotosPicker("Choose Photo", selection: $pick, matching: .images)
    .accessibilityIdentifier("photo.pick")
    .onChange(of: pick) { _, item in
        Task {
            if let data = try? await item?.loadTransferable(type: Data.self) { model.setPhoto(data) }
        }
    }
```

Seed the simulator's library with `xcrun simctl addmedia booted photo.jpg`.

The camera needs `NSCameraUsageDescription` and a device. SwiftUI has no
camera view, so wrap `UIImagePickerController`:

```swift
struct CameraPicker: UIViewControllerRepresentable {
    var onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onImage(image) }
            parent.dismiss()
        }
    }
}
```

Show the camera button only when
`UIImagePickerController.isSourceTypeAvailable(.camera)` is true. In the
simulator it is false, so offer `PhotosPicker` there.

## Share sheet

```swift
ShareLink(item: exportURL, preview: SharePreview("Sessions.csv"))
    .accessibilityIdentifier("export.share")
ShareLink(item: "I finished 8 rounds.", subject: Text("Workout"))
```

Write the file to `FileManager.default.temporaryDirectory` first, then
share its URL.

## Deep links

```yaml
info:
  properties:
    CFBundleURLTypes:
      - CFBundleURLName: com.you.app
        CFBundleURLSchemes: [yourapp]
```

```swift
WindowGroup { RootView() }
    .onOpenURL { url in router.open(url) }   // yourapp://action/start, yourapp://item/<uid>
```

Test with `xcrun simctl openurl booted yourapp://action/start`.

To open another app by its scheme with `canOpenURL`, list that scheme in
`LSApplicationQueriesSchemes` (Tabata lists `spotify`).

Universal links (`https://example.com/...` opening the app) need the
entitlement `com.apple.developer.associated-domains: [applinks:example.com]`
and an `apple-app-site-association` file at
`https://example.com/.well-known/apple-app-site-association`. Check them
on a device.

## SwiftData with CloudKit

```yaml
entitlements:
  properties:
    com.apple.developer.icloud-container-identifiers: [iCloud.com.you.app]
    com.apple.developer.icloud-services: [CloudKit]
    aps-environment: development
info:
  properties:
    UIBackgroundModes: [remote-notification]
```

```swift
// inMemory is true when AppConfig saw -APP_STORE memory. Tests never sync.
let config = inMemory
    ? ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    : ModelConfiguration(cloudKitDatabase: .private("iCloud.com.you.app"))
```

The model rules CloudKit needs:

- Every attribute is optional or has a default value.
- No `@Attribute(.unique)`.
- Every relationship is optional and has an inverse.

With the default `.automatic`, adding the iCloud entitlement turns sync on
for the store. A model that breaks a rule then fails when the container
loads, at launch. Deploy the schema to production in CloudKit Console
before the first TestFlight build. Prove sync on two devices signed into
the same Apple Account.

## StoreKit 2

No entitlement key. Test with a StoreKit configuration file (in Xcode:
File, New, StoreKit Configuration File), set on the scheme's run action
in `project.yml` with `storeKitConfiguration`.

```swift
import StoreKit

guard let pro = try await Product.products(for: ["com.you.app.pro"]).first else { return }
let result = try await pro.purchase()
if case .success(.verified(let transaction)) = result {
    unlock(transaction.productID)
    await transaction.finish()
}

// At launch: purchases made elsewhere, renewals, refunds.
Task {
    for await update in StoreKit.Transaction.updates {
        if case .verified(let transaction) = update {
            unlock(transaction.productID)
            await transaction.finish()
        }
    }
}

// What the person owns right now.
for await entitlement in StoreKit.Transaction.currentEntitlements {
    if case .verified(let transaction) = entitlement { unlock(transaction.productID) }
}
```

`ProductView`, `StoreView`, and `SubscriptionStoreView` give a ready-made
store screen. The `app-store` skill covers the products in App Store
Connect.

## Push notifications

Needs a server that holds an APNs key and sends to device tokens. The app
side:

```yaml
entitlements:
  properties:
    aps-environment: development
```

```swift
// After the user allows notifications:
UIApplication.shared.registerForRemoteNotifications()

// In the AppDelegate:
func application(_ application: UIApplication,
                 didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
    let token = deviceToken.map { String(format: "%02x", $0) }.joined()
    Backend.register(token)
}
```

Fake a delivery in the simulator with
`xcrun simctl push booted com.you.app payload.apns`:

```json
{ "aps": { "alert": { "title": "Order ready", "body": "Table 4" }, "sound": "default" } }
```

## Privacy manifest

`App/PrivacyInfo.xcprivacy` lists the required-reason APIs the app calls.
Tabata declares two:

| API | Category | Reason |
| --- | --- | --- |
| `UserDefaults`, `@AppStorage` | `NSPrivacyAccessedAPICategoryUserDefaults` | `CA92.1` |
| `ProcessInfo.systemUptime` | `NSPrivacyAccessedAPICategorySystemBootTime` | `35F9.1` |

Add a row when an integration starts calling another one. The `app-store`
skill checks the manifest before upload.
