# Pipe Buyer mobile version status — Firebase release registry

Status: implementation proposed in GitHub PR; **not deployed** to Firebase,
TestFlight or the App Store by the code change alone.

Production Firebase project (per existing release runbook): flutter-flow-pipe.

## What users see

One 30 px-tall row under the mobile navigation drawer account card:

- Installed version/build from the repo-controlled PublicReleaseConfiguration.appVersion
  (checked against pubspec.yaml by release_version_contract_test.dart).
- Green **Up to date** only when a valid Firebase production manifest confirms it.
- Amber **N updates behind** for the count of published, later builds.
- Red **Update required** when the installed build is older than
  minimumSupportedBuild.
- Grey **Status unavailable** when offline, blocked by rules, missing metadata,
  unsupported platform, or a malformed manifest. Never assume current.

Tapping opens App information and **Copy support info**. No user identifiers
are copied. A store link is offered only when the published URL is HTTPS and
on apps.apple.com or play.google.com.

## Firebase documents (Firestore)

Two fixed document IDs in the app_release_status collection:

- app_release_status/ios_production
- app_release_status/android_production

Fields:

| Name | Type | Meaning |
|---|---|---|
| latestVersion | string | Version name of latest *publicly live* production build |
| latestBuild | integer | Build number of that version |
| publishedBuilds | array of distinct positive integers | Every production build that has become publicly available on this platform, including the latest; never add TestFlight-only builds |
| minimumSupportedBuild | integer, optional | Oldest still-supported build; must not exceed latestBuild |
| storeUrl | string, optional | Real HTTPS Apple/Google app listing link |
| updatedAt | timestamp, optional | Operator update time |

Example **illustration only** (not a claim about the App Store):

    ios_production:
      latestVersion: "1.0.5"
      latestBuild: 14
      publishedBuilds: [14]
      minimumSupportedBuild: 14

Use the *actual* currently published App Store version and historical builds,
not the example. Store the Apple and Android manifests independently.

### Critical release sequencing

1. Merge the reviewed implementation after green Flutter, Functions and
   Firestore security-rule tests.
2. Deploy **only the approved** Firestore rules and Functions using the
   protected production workflow. Verify public document GET and denied writes.
3. Seed ios_production and android_production with real, publicly live
   store release history. Do not infer it from GitHub commit or build counters.
   Use Firebase Console or a privileged, audited release operator process.
4. Build and TestFlight-test a new iOS binary after incrementing both
   pubspec.yaml and PublicReleaseConfiguration.appVersion identically.
5. Submit the binary through the established App Store Connect workflow.
   The menu UI cannot appear on existing installed binaries until users
   receive that new approved app.
6. **Only after** each new version becomes publicly available on that store,
   append its build number to publishedBuilds and update latestBuild and
   latestVersion. Never count rejected, unreleased, or TestFlight builds.
7. Reopen the drawer on a previous build to verify the exact count, and on
   the published build to verify **Up to date**.

The manifest needs a controlled update with each public release. This is
not currently automated by App Store Connect.

## Security and support

Firestore rules allow fixed-document get without login, but never allow
client listing or writing release metadata. Only privileged Firebase
administrators/release workflows can publish records.

New support tickets attach a **client-reported** clientRelease object:
version (major.minor.patch+build), platform, releaseSha. Server-side
validation bounds these fields before persisting them on the private case.
Existing clients remain compatible; their cases have no clientRelease.
Support can see the reported platform and version in the case dialog.

Client-reported build metadata helps triage but is **not a security proof**.
Do not authorize features, payments or privileged operations using it.
No background installation tracking or device fingerprints are added.

## Tests and release acceptance

- Flutter: flutter test test/app_release_status_test.dart
- Flutter: flutter test test/pipebuyer_version_status_line_test.dart
- Flutter: flutter test test/release_version_contract_test.dart
- Functions: node --test firebase/functions/test/support_policy.test.js
  (run from the repository root with dependencies installed)
- Firestore rules: run the existing emulator rules tests using the repository
  command and confirm both public read and rejected client writes.
- Full GitHub Quality checks and a real iOS TestFlight screenshot are still
  required before the App Store submission.

No change should be described as live until the protected deployment and
store rollout evidence is recorded.
