---
name: testflight
description: Put an iPhone app on the user's own phone through TestFlight, from the Apple Developer membership and signing to the App Store Connect record, tools/release.sh, an internal tester group, and automatic updates. Use when the user wants the app on their iPhone, asks for a TestFlight build, a new build, or why an upload or signing step failed.
argument-hint: "[what changed, for the test notes]"
allowed-tools: Bash(tools/*) Bash(xcodebuild *) Bash(security *) Read Edit
---

# TestFlight

Use [internal testing](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/) for a personal beta. Each build expires after 90 days.
Apple processes the binary. The public cannot download an internal-only build.
Before uploading, confirm the account, app, access and intended audience with the user.
Check all internal groups, especially automatic distribution and all-team groups.
An internal-only flag alone does not restrict a build to one tester.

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
      a unique SKU. Limit access where the account permits it.

   Without the record, the upload fails with `Error Downloading App
   Information`, and `release.sh` says so.

4. **Upload.** Check the app, team and existing automatic groups with the user first. Confirm the upload.

   ```bash
   tools/release.sh --upload
   # UPLOAD OK: App Store Connect is processing the build.
   ```

   `ExportOptions.plist` uploads with `testFlightInternalTestingOnly` (this
   build can never go to the App Store) and `manageAppVersionAndBuildNumber`
   (App Store Connect picks the next build number, so you never bump it by
   hand). Verify the export compliance declaration against the app and dependencies
   before relying on the template default.

5. **Wait for processing.** Check the TestFlight tab and resolve any compliance prompts.

6. **Create a group.** In TestFlight > Internal Testing, create a group containing
   only yourself. Add the build, enter What to Test and verify the tester list.
   Enable automatic distribution only if you want future builds shared with this group.

7. **On the iPhone**: install TestFlight from the App Store, open the
   invitation email (or TestFlight shows the app directly for internal
   testers), tap Install. Optionally turn on Automatic Updates for the app in TestFlight.

8. **Write what to test.** In the build's "What to Test", list the
   `[manual]` acceptance lines of the stories in this build: haptics,
   notifications, background behavior. The user checks them on the phone.

## Later builds

Steps 1, 2, 4, and 8. Automatic distribution assigns builds to a group. Automatic Updates is a separate setting on the phone. Builds expire after 90 days: upload a new one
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
- For Missing Compliance, review the export questions in App Store Connect.
- Verify [Apple’s current SDK requirements](https://developer.apple.com/support/upcoming-requirements/) before archiving.
- The privacy manifest (`App/PrivacyInfo.xcprivacy`) must list every
  required-reason API the app and its packages use, or the upload gets a
  warning email and the App Store later rejects it.

Done when the build shows as Testing in App Store Connect, the user's
internal group has it, and the user knows to open TestFlight on the phone.
