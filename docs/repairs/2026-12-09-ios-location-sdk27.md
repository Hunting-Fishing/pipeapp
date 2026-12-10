# iOS foreground location and SDK 27

App Store Connect accepted 1.0.8 (17) with warnings ITMS-90683 and ITMS-90725.
The app uses foreground location for user-initiated map actions. The Apple
Geolocator implementation is updated to 2.5.0 so its Swift package honors
the foreground-only flag. Both iOS workflows build using Xcode 27 and inspect
the compiled app for the foreground purpose string, the background location
mode and the Always authorization selector.

Before distributing a new build, verify the mobile preflight and check on an
iPhone that a map pin can use current location with While Using the App
permission and can still be placed manually after permission is denied.
Verify App Store Connect processing after the next authorized upload.
