# 2026-12-04 — iOS drawer version status missing

## Symptom

The live iOS Pipe Buyer navigation drawer shows the account profile card
but no app version or updates-behind indicator.

## Verified cause

This was only a previously approved visual design, not part of the
published mobile build. The existing Flutter About page reports
PublicReleaseConfiguration.appVersion, currently 1.0.5+14 in main when
inspected, but the actual drawer in lib/marketplace/oil_gas_marketplace.dart
rendered no version widget. There was also no app-release manifest reader or
published-release registry in Firestore rules.

The repository's current app version is **not evidence of which build Apple
is distributing**; App Store Connect must verify that independently.

## Targeted correction (review branch, not yet live)

- Add a compact PipeBuyerVersionStatusLine immediately after the account row
  at the existing drawer insertion point; preserve all existing navigation.
- Reuse the source-controlled app-version identity and Firestore SDK already
  present. No new package dependency.
- Read a fixed, public, server-controlled app_release_status document per
  iOS/Android production platform and count *published* builds newer than the
  installed build. Do not infer updates from numeric build gaps.
- Treat unreadable, missing or invalid manifests as unknown, never green.
- Copy release details without personal identifiers from the information
  dialog, and attach bounded client-reported build context to new support cases.
- Add Flutter model/widget, Functions policy, and Firestore rules tests.
- Provide an explicit release-management runbook; the registry must reflect
  actually published App Store/Play releases, not pending submissions.

## Validation / rollout state

Code has been staged on a feature branch for PR and review.
Flutter SDK and Firebase emulator are not available in this execution
environment, so no test pass or deployed state is claimed.

Before calling this fixed in production:

1. Review and merge only after green CI and emulator security checks.
2. Deploy the Firestore rules and server validation changes through the
   protected production release workflow.
3. Create accurate per-platform manifests from actual App Store/Play history.
4. Produce a new signed iOS build, verify the indicator in TestFlight, and
   submit through App Store Connect.
5. Verify a real App Store installation on iPhone, including an offline case,
   a fully current build, and a previous public build with newer releases.

## Regression prevention

Keep the drawer widget and parser tests in CI. Do not represent a design
image, a GitHub commit, or a Firebase configuration change as a published
iOS application change. Update release metadata only once the store
version becomes publicly available.
