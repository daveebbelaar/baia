---
name: app-store
description: Take an iPhone app from TestFlight to the App Store, with the review guideline check, privacy policy and privacy label, privacy manifest, age rating, screenshots from the simulator, listing text, the release build, submission, and phased release. Use when the user wants the app on the App Store, asks what App Review needs, or got a rejection.
argument-hint: "[version]"
allowed-tools: Bash(tools/*) Bash(xcrun simctl *) Read Write Edit
---

# App Store

TestFlight is enough for an app only you use. The App Store is for an app
other people find and install. It adds four things TestFlight does not ask
for: a public listing, a privacy policy, an age rating, and App Review.

Submitting is a publish action: the user decides when. Prepare everything,
show it, and let the user press **Add for Review** and **Release** unless
they told you to.

## 0. Is it ready?

Read Apple's App Review Guidelines for the parts that reject most apps, and
check each against the app:

| Guideline | What it means | Check |
| --- | --- | --- |
| 2.1 Completeness | No placeholders, no crashes, every URL works | `tools/test.sh` green; every link in the app opens |
| 4.2 Minimum functionality | More than a website in a wrapper or a single trivial screen | The brief's main jobs all work |
| 4.3 Spam | Not a copy of what is already everywhere | One thing the app does better or differently, written in the listing |
| 5.1.1 Privacy | A privacy policy, in the app and in App Store Connect | A Settings row links to it |
| 5.1.1(v) Account deletion | If people can make an account, they can delete it in the app | Only if the app has accounts |
| 4.8 Login services | Google or Facebook login needs an equal option like Sign in with Apple | Only if the app has third-party login |

A local-data app with no accounts, like the template, passes the last two by
having none.

Done when every row is checked or does not apply.

## 1. The release build

`tools/release.sh --upload` uploads TestFlight-only builds. For the store, set
`testFlightInternalTestingOnly` to `false` in `ExportOptions.plist`, set
`MARKETING_VERSION` in `project.yml` (1.0.0 for the first release), and run
it. The same build then goes to external testers and to App Review.

```bash
tools/test.sh && tools/snap.sh && tools/release.sh --upload
```

Since April 2026 every upload must be built with Xcode 26 and the iOS 26 SDK.

## 2. Privacy

Three separate things, all required:

1. **Privacy manifest** in the build: `App/PrivacyInfo.xcprivacy`. Every
   required-reason API needs a reason code: UserDefaults `CA92.1` (the app's
   own data), file timestamps `C617.1`, system boot time `35F9.1`, disk
   space `E174.1`. Swift packages bring their own manifests; check them.
2. **App Privacy label** in App Store Connect (App Privacy > Get Started):
   which data the app collects and why. A local-only app with no analytics
   answers "No, we do not collect data". Third-party SDKs count as your
   collection.
3. **Privacy policy URL**: a public page that says what the app collects
   (for a local app: nothing leaves the phone), and a contact. Link it from
   the app's Settings too. A simple page on the user's own site or a GitHub
   Pages site works.

## 3. Screenshots

One set at the 6.9 inch size (1320 x 2868 or 1290 x 2796, portrait, PNG or
JPEG, no transparency) covers every iPhone. iPad screenshots are needed only
if the app runs on iPad; the template is iPhone only (`TARGETED_DEVICE_FAMILY: "1"`).

Take them from the simulator with the same snapshot test, on the large phone:

```bash
SIM_DEVICE="iPhone 17 Pro Max" SNAP_DIR=/tmp/<App>-store tools/snap.sh
sips -g pixelWidth -g pixelHeight /tmp/<App>-store/*-light.png | head
```

Pick three to six screens that show the main jobs in order. Seed data must
look real: names a person would use, no "Test 1". Captions on top are
optional; if you add them, render them with a small SwiftUI or HTML page,
not by hand.

## 4. The listing

In App Store Connect, on the app's version page:

| Field | Rule |
| --- | --- |
| Name | 30 characters, unique on the store |
| Subtitle | 30 characters: what it does, not "the best" |
| Description | Up to 4,000 characters. First two lines carry it: what it is, who it is for |
| Keywords | 100 bytes, comma separated, no spaces after commas, no words already in the name |
| Support URL | A page with a real way to reach the user |
| Category | The brief's category; `INFOPLIST_KEY_LSApplicationCategoryType` in `project.yml` should match |
| Age rating | Answer the questionnaire. The tiers are 4+, 9+, 13+, 16+, 18+. Submissions are blocked until it is answered |
| Copyright | "2026 <Name>" |
| App Review notes | How to try the main job in one minute. A demo account if there is a login |

Write the text in the user's voice. Show it to the user before it goes in.

**EU**: every developer declares trader status (Business > Agreements, Tax,
and Banking, or the app's App Information). A trader's address and phone show
on EU product pages; a hobbyist who does not sell is usually not a trader.
Without a declaration the app is not shown in EU storefronts. This is the
user's legal call; ask.

## 5. Submit

1. Version page: pick the build, fill every field, answer the export
   compliance question if `ITSAppUsesNonExemptEncryption` is missing.
2. Choose the release: manual (the user presses Release after approval) for
   a first version.
3. **Add for Review**, then **Submit**. The user does this, or tells you to.

Apple reviews most submissions within 24 to 48 hours. A rejection comes with
the guideline number and a message in App Store Connect: fix the cause, reply
in Resolution Center if it was a misunderstanding, and submit a new build if
code changed.

## 6. Updates

Bump `MARKETING_VERSION`, write "What's New", upload, submit. **Phased
release** rolls an update out to automatic-update users over 7 days (1%, 2%,
5%, 10%, 20%, 50%, 100%) and can be paused if crash reports climb
(Xcode > Organizer > Crashes).

## Automation

The App Store Connect API can set metadata, screenshots, and submissions
once the app record exists; it cannot create the app. fastlane `deliver`
wraps it (`fastlane deliver init` pulls the current listing into files you
can keep in git). Worth it from the second release on.

Done when the build is uploaded without the TestFlight-only flag, the
listing, screenshots, privacy label, privacy policy, and age rating are
filled in, and the user has the version page open, ready to press Add for
Review.
