---
name: testflight
description: Put an iPhone app on the user's own phone through TestFlight, from the Apple Developer membership and signing to the App Store Connect record, tools/release.sh, an internal tester group, and automatic updates. Use when the user wants the app on their iPhone, asks for a TestFlight build, a new build, or why an upload or signing step failed.
argument-hint: "[what changed, for the test notes]"
allowed-tools: Bash(tools/*) Bash(xcodebuild *) Bash(security *) Read Edit
---

# TestFlight

TestFlight is the easy way to get your own app on your own phone and keep it
there. For a personal app it is all you need: no App Review for internal
testers, no store listing, no privacy policy. Each build runs for 90 days,
and the TestFlight app installs new builds on its own.

Nothing here goes public. Internal testing reaches only people on your App
Store Connect team (up to 100). Uploading still sends your build to Apple:
do it when the user asked for a build.

## What it takes

| Need | Why | Cost |
| --- | --- | --- |
| Apple Developer Program membership | TestFlight and the App Store need it | US$99 a year. Individual: your legal name is the seller. Organization: a company and a D-U-N-S number |
| Xcode signed in to that Apple Account | Signs and uploads (Xcode > Settings > Accounts) | Free |
| An app record in App Store Connect | Uploads attach to it by bundle id | Free, made once |
| The TestFlight app on the iPhone | Installs and updates the builds | Free, App Store |

A free Apple Account can run the app on a plugged-in iPhone from Xcode, but
the install expires after 7 days and there is no TestFlight.

Check what exists:

```bash
security find-identity -v -p codesigning     # "Apple Development: <name> (<id>)"
security find-certificate -a -c "Apple Development" -p | openssl x509 -noout -subject   # OU= is the team id
grep DEVELOPMENT_TEAM project.yml
```

## Steps

1. **Pass the checks.** A build that fails a test does not go out.

   ```bash
   tools/test.sh && tools/snap.sh && tools/grid-lint.sh
   ```

2. **Archive.** This proves signing works before anything is uploaded.

   ```bash
   tools/release.sh --archive
   # ARCHIVE OK ~/Library/Developer/<App>/<App>.xcarchive
   ```

   On a signing error: `DEVELOPMENT_TEAM` in `project.yml` must be the paid
   team, and Xcode must be signed in to an Apple Account on that team.
   `-allowProvisioningUpdates` lets Xcode make the certificates and profiles
   it needs.

3. **Make the app record, once.** The App Store Connect API cannot create
   apps, so this is a web step (or Xcode's Organizer > Distribute App flow,
   which offers to create it). A person signed in to the Apple Account does
   it, or an agent in a browser where they are signed in:

   1. Register the bundle id if it is not in the list:
      https://developer.apple.com/account/resources/identifiers/add/bundleId
      (App IDs, App, explicit, the exact bundle id from `project.yml`).
   2. https://appstoreconnect.apple.com/apps, **+**, **New App**: iOS, a name
      (unique across the whole App Store, like "Reps by Dave"; the Home Screen
      still shows the short display name), primary language, the bundle id,
      a SKU (any text, like the bundle id), full access.

   Without the record, the upload fails with `Error Downloading App
   Information`, and `release.sh` says so.

4. **Upload.**

   ```bash
   tools/release.sh
   # UPLOAD OK: App Store Connect is processing the build.
   ```

   `ExportOptions.plist` uploads with `testFlightInternalTestingOnly` (this
   build can never go to the App Store) and `manageAppVersionAndBuildNumber`
   (App Store Connect picks the next build number, so you never bump it by
   hand). `ITSAppUsesNonExemptEncryption = NO` in `project.yml` skips the
   export compliance question on every upload; set it to YES only if the
   app has its own encryption beyond HTTPS.

5. **Wait for processing**, 5 to 30 minutes. The build shows under the app's
   TestFlight tab, first as Processing.

6. **Add the tester, once per app.** TestFlight tab > Internal Testing > **+**:
   a group (like "Me"), turn on automatic distribution, add yourself. Every
   later build reaches the group on its own.

7. **On the iPhone**: install TestFlight from the App Store, open the
   invitation email (or TestFlight shows the app directly for internal
   testers), tap Install. Turn on Automatic Updates for the app in TestFlight.

8. **Write what to test.** In the build's "What to Test", list the
   `[manual]` acceptance lines of the stories in this build: haptics,
   notifications, background behavior. The user checks them on the phone.

## Later builds

Steps 1, 2, 4, and 8. With automatic distribution on, the phone updates
itself once processing is done. Builds expire after 90 days: upload a new one
before then, even with no changes.

## With an API key instead of an Xcode login

For CI or a Mac with no Xcode login: an App Store Connect **Team** key
(Users and Access > Integrations > App Store Connect API; Individual keys
cannot sign). Keep the `.p8` out of git, in the keychain or a secrets
manager, and add to both `xcodebuild` calls in `release.sh`:

```bash
-authenticationKeyPath ~/.appstoreconnect/AuthKey_<KEY_ID>.p8 \
-authenticationKeyID <KEY_ID> -authenticationKeyIssuerID <ISSUER_ID>
```

## Straight to a plugged-in iPhone

For a quick try without TestFlight: connect and trust the iPhone, turn on
Developer Mode (Settings > Privacy & Security), open the project in Xcode,
pick the phone, and Run. With a free Apple Account it works for 7 days.

## Gotchas

- `Error Downloading App Information`: no app record for this bundle id.
  Step 3.
- "Access Unavailable" on Identifiers, no **+** next to Apps, or uploads
  refused: Apple updated the Program License Agreement. The Account Holder
  must accept it at https://developer.apple.com/account (Review agreement).
  It is a legal agreement, so the person accepts it, never the agent.
- `No profiles for '<bundle id>' were found`: Xcode is not signed in, or the
  team in `project.yml` is not the paid one.
- Two teams in the keychain (a company and a personal one): the template's
  scaffold script picks the first certificate. Check `DEVELOPMENT_TEAM`.
- A build stuck in Processing for over an hour, or "Missing Compliance": set
  `ITSAppUsesNonExemptEncryption` and upload again.
- Every upload must come from Xcode 26 or later with the iOS 26 SDK.
- The privacy manifest (`App/PrivacyInfo.xcprivacy`) must list every
  required-reason API the app and its packages use, or the upload gets a
  warning email and the App Store later rejects it.

Done when the build shows as Testing in App Store Connect, the user's
internal group has it, and the user knows to open TestFlight on the phone.
