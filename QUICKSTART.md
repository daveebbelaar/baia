# Build an iPhone app in eight steps

Start with one thing you want the app to do. You can run it on your own iPhone with a free Apple Account. TestFlight is optional.

**1. Set up your Mac.** Install [Xcode](https://developer.apple.com/xcode/), open it once and download an iOS Simulator runtime. Install XcodeGen with `brew install xcodegen`. Check the [requirements](README.md#requirements) before you start.

**2. Install Build Any iOS App.** Follow the [Claude Code or Codex instructions](README.md#install) for the tool you use. Open a new, empty folder in that tool.

**3. Describe the first version.** Replace the brackets and paste this prompt.

> Use BAIA to build a native iPhone app called [name] for [who will use it]. I want to [one action]. When I do that, I should see [result]. Ask me about anything unclear. Show me the first screen and a short test plan before you write code.

**4. Build the first screen.** Review the plan. Ask BAIA to create the SwiftUI project with a unique bundle ID, build the first feature and run it in [Simulator](README.md#test-in-simulator). Check that you can complete the action from step 3.

**5. Test and refine it.** Try an empty screen, a mistake and a restart. Describe what you saw and what you expected. Ask BAIA to fix one issue, add a test and run it again. Check larger text, dark mode and the [Home Screen icon](skills/design/app-icon/SKILL.md).

## 6. Install it on your iPhone for free

1. On your Mac, open **Xcode → Settings** and sign in with your Apple Account. Xcode calls your free team **Personal Team**.
2. Connect your unlocked iPhone to your Mac. Tap **Trust** if asked. If prompted, turn on **Settings → Privacy & Security → Developer Mode** on the phone, restart and confirm.
3. Open the `.xcodeproj` file. Select the app target, open **Signing & Capabilities**, enable **Automatically manage signing** and choose your **Personal Team**. Ask BAIA to save that team ID in `project.yml` so it survives the next project rebuild.
4. Choose your iPhone in Xcode’s device menu and press **⌘R**. Once the app opens, stop the run in Xcode, unplug the phone and open the app from the Home Screen. Try the action you described in your first prompt.

**You can stop here.** After [seven days](https://developer.apple.com/help/account/basics/about-your-developer-account/), the free install expires. Reconnect your phone and press **⌘R** in the same project to rebuild and reinstall. You can do this for free each week. Skip to step 8 to make changes.

## 7. Decide whether you need TestFlight (optional)

Want to skip the weekly reinstall or invite friends? With TestFlight you install updates on your phone, and each build works for [up to 90 days](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/). You can keep the app off the public App Store. The developer needs an [Apple Developer Program membership](https://developer.apple.com/programs/whats-included/) (US$99 a year). Testers use the free [TestFlight app](https://apps.apple.com/us/app/testflight/id899247664).

If you decide to use TestFlight, switch to your paid team and [register the bundle ID and create the app record](skills/ship/testflight/SKILL.md#steps). Check which groups get builds automatically. In Xcode, choose **Product → Archive**, then **Distribute App** in Organizer.

- **Just you.** Choose **TestFlight Internal Only**. When Apple finishes processing the build, assign it to an internal group containing only you. Accept the invitation on your iPhone and tap **Install** in TestFlight.
- **Friends.** Choose **App Store Connect**. An internal-only build can’t go to friends. [Create an external group](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/), add the build and submit it for TestFlight review. Once Apple approves it, invite friends by email.

## 8. Update your app

Ask for one change and repeat your test in Simulator. On the free route, reconnect your iPhone and press **⌘R**. With TestFlight, [upload a new build](skills/ship/testflight/SKILL.md#later-builds), share it with your group and tap **Update** on your phone. Upload a fresh build before the old one expires to keep testing.
