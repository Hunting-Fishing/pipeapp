# Pipe Buyer mobile login repair

9 December 2026 · Proposed candidate **1.0.7 (16)** · Pending native verification

## What changed

The signed-out mobile route displayed the shared account form immediately.
Its compact layout drew a text wordmark and lacked the approved welcome screen.
The native iOS and Android route now opens the welcome screen from the December
4 reference `8246.webp`. Web and desktop keep their direct form entry.

The header photograph was recreated from the reference. The logo is the existing
`pipe_buyer_logo_transparent.png` with the existing light-on-dark variant for
dark forms. Text and controls are live Flutter widgets. The [Google mark](https://developers.google.com/static/identity/images/g-logo.png)
is bundled locally. The header, waves, footer and feature icons need no network.
Buy, Sell, Negotiate and Dispatch describe marketplace features. They do not
grant access before sign-in.

Sign Up opens the existing personal or business registration form. Sign In
opens the email form with recovery. Both forms and the welcome screen share
the Google and iOS-only Apple handlers. Firebase credentials, MFA, email
verification, profiles and the successful route result are unchanged. Back
clears the password and returns to welcome. Only optional entry can dismiss
the entire route before signing in.

## Visual checks

These are Flutter widget renders with simulated insets and bundled fonts.
System chrome and real provider dialogs require a device.

| iOS · 390 × 844 | Android · 360 × 800 |
| --- | --- |
| ![iOS welcome](mobile-welcome-ios.png) | ![Android welcome](mobile-welcome-android.png) |

Also inspected 375 × 667 and 320 × 568 at 200% text. The fixed-height Apple
control clipped enlarged text. Narrow layouts now switch to a wrapping Apple
button using the same handler. Small screens scroll to keep every action reachable.

## Automated verification

- Flutter 3.44.6 and Dart 3.12.2 with locked dependencies.
- `dart analyze lib test` reported no issues.
- All 699 Flutter tests passed with the continuous-integration environment.
- Nine new widget tests cover the logo, both account paths, validation,
  navigation guards, password clearing, desktop fallback, provider visibility
  and enlarged controls in portrait and landscape.
- 15 Node checks passed across OAuth branding, mobile links and support policy.
- Mobile preflight includes the welcome and accessibility tests.

## Release checks

Base `53010afb8ce28e7aec810f3ccd8267c3433840a3` is merged PR #284.
Its Flutter version is 1.0.6+15. Keep build 284 and the earlier upload intact.
The proposed identifier follows the source version. Confirm availability in
both stores before signing. Keep `pubspec.yaml` and
`PublicReleaseConfiguration.appVersion` aligned if it changes.

- [ ] Verify the reviewed commit passes Android bundle compilation, unsigned
      iOS compilation and the repository rules checks.
- [ ] Test on Android and iPhone using test accounts. Check new personal and
      business accounts, existing email login, recovery, verification, MFA,
      Google and Apple success and cancellation, offline errors, deep links,
      session restoration, logout and keyboard dismissal.
- [ ] Check the separate iOS location-purpose warning (ITMS-90683) against the
      intended release source. This UI change leaves permissions untouched.
- [ ] Confirm store version availability, sign the approved candidate and
      verify identifiers, versions, signatures and hashes. Confirm the version
      drawer, update status and support diagnostics match the actual build.
- [ ] Keep store submission, distribution and the published-build registry
      unchanged until release approval and the appropriate rollout stage.

For rollback before release, close the draft or revert this change on the
candidate branch. No Firebase migration or account-data rollback is required.
