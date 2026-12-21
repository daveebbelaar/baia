# Build an iPhone app in eight steps

Start with one thing you want the app to do. You can run it on your own iPhone with a free Apple Account. TestFlight is optional.

**1. Set up your Mac.** Install [Xcode](https://developer.apple.com/xcode/), open it once and download an iOS Simulator runtime. Install XcodeGen with `brew install xcodegen`. Check the [requirements](README.md#requirements) before you start.

**2. Install Build Any iOS App.** Follow the [Claude Code or Codex instructions](README.md#install) for the tool you use. Open a new, empty folder in that tool.

**3. Describe the first version.** Replace the brackets and paste this prompt.

> Use BAIA to build a native iPhone app called [name] for [who will use it]. I want to [one action]. When I do that, I should see [result]. Ask me about anything unclear. Show me the first screen and a short test plan before you write code.

**4. Build the first screen.** Review the plan. Ask BAIA to create the SwiftUI project with a unique bundle ID, build the first feature and run it in [Simulator](README.md#test-in-simulator). Check that you can complete the action from step 3.

**5. Test and refine it.** Try an empty screen, a mistake and a restart. Describe what you saw and what you expected. Ask BAIA to fix one issue, add a test and run it again. Check larger text, dark mode and the [Home Screen icon](skills/design/app-icon/SKILL.md).

**6. Run it on your iPhone.** Sign in to Xcode with your [Apple Account](https://developer.apple.com/help/account/basics/about-your-developer-account/). Ask BAIA to set your team in `project.yml` and regenerate the project. Connect and trust your iPhone. Open the generated `.xcodeproj`, select your phone, enable Developer Mode if prompted and press **⌘R**. With a free Personal Team, run it again after seven days.

**7. Set up a private beta (optional).** [Apple Developer Program membership](https://developer.apple.com/programs/) costs US$99 a year. Switch to your paid team. [Register your bundle ID and create an app record](skills/ship/testflight/SKILL.md#steps). Check automatic distribution. Archive and upload as **TestFlight Internal Only**. Assign the build to a group containing just you. Accept the invitation on your iPhone and tap **Install** in [TestFlight](https://apps.apple.com/us/app/testflight/id899247664).

**8. Update your app.** Ask for one improvement and repeat the original test. Run from Xcode again, or [upload a new build](skills/ship/testflight/SKILL.md#later-builds) to the same group and tap **Update** in TestFlight. Each beta build lasts [up to 90 days](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/).
