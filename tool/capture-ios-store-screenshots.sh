#!/usr/bin/env bash
set -euo pipefail

capture() {
  export GCLOUD_PROJECT="$PIPE_CAPTURE_PROJECT"
  node firebase/functions/scripts/seed_visual_sandbox.js > "$RUNNER_TEMP/pipe-store-seed.log" 2>&1 || {
    tail -12 "$RUNNER_TEMP/pipe-store-seed.log"
    exit 1
  }
  node <<'JS'
const assert = require('node:assert/strict');
const {createRequire} = require('node:module');
const {resolve} = require('node:path');
assert.ok(process.env.FIREBASE_AUTH_EMULATOR_HOST);
assert.match(process.env.GCLOUD_PROJECT, /^demo-/);
const functionsRequire = createRequire(resolve('firebase/functions/package.json'));
const {initializeApp} = functionsRequire('firebase-admin/app');
const {getAuth} = functionsRequire('firebase-admin/auth');
initializeApp({projectId: process.env.GCLOUD_PROJECT});
getAuth().updateUser('visual-buyer', {password: process.env.PIPE_CAPTURE_PASSWORD})
  .catch((error) => { console.error(error.message); process.exitCode = 1; });
JS
  app=build/ios/iphonesimulator/Runner.app
  samples=build/ios-store-screenshots
  mkdir -p "$samples"
  for type in iphone ipad; do
    device="$PIPE_CAPTURE_IPHONE"
    [[ "$type" != ipad ]] || device="$PIPE_CAPTURE_IPAD"
    echo "Booting the $type simulator"
    python3 - "$device" <<'PY'
import subprocess, sys
subprocess.run(["xcrun", "simctl", "bootstatus", sys.argv[1], "-b"], check=True, timeout=240)
PY
    xcrun simctl status_bar "$device" override --time '9:41' --dataNetwork wifi \
      --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4 \
      --batteryState unplugged --batteryLevel 100
    xcrun simctl install "$device" "$app"
    xcrun simctl launch "$device" "$PIPE_CAPTURE_APP_ID"
    sleep 25
    xcrun simctl io "$device" screenshot "$RUNNER_TEMP/pipe-store-$type.png"
    sips -s format jpeg -s formatOptions 100 "$RUNNER_TEMP/pipe-store-$type.png" \
      --out "$samples/PipeBuyer-$type-Marketplace.jpg"
    pixel_size="$(sips -g pixelWidth -g pixelHeight "$samples/PipeBuyer-$type-Marketplace.jpg" | awk '/pixel(Width|Height):/ { print $2 }' | paste -sd x -)"
    case "$type:$pixel_size" in
      iphone:1206x2622|iphone:1179x2556|ipad:2064x2752|ipad:2048x2732) ;;
      *) echo "Unexpected App Store screenshot size $type:$pixel_size" >&2; exit 1 ;;
    esac
    xcrun simctl shutdown "$device"
  done
  shasum -a 256 "$samples"/*.jpg > "$samples/SHA256SUMS"
}

if [[ "${1:-}" == capture ]]; then
  capture
  exit
fi

export PIPE_CAPTURE_PROJECT=demo-pipe-store-screens
export PIPE_CAPTURE_PASSWORD
PIPE_CAPTURE_PASSWORD="$(openssl rand -hex 18)"
app_id=Pipe.Buyerapp
export PIPE_CAPTURE_APP_ID="$app_id"

devices="$(xcrun simctl list devices available --json)"
export PIPE_CAPTURE_IPHONE PIPE_CAPTURE_IPAD
PIPE_CAPTURE_IPHONE="$(python3 -c '
import json,sys
devices = json.load(sys.stdin)["devices"]
for name in ("iPhone 17 Pro", "iPhone 16 Pro", "iPhone 17", "iPhone 16", "iPhone 15"):
    for runtime in reversed(list(devices.values())):
        for device in runtime:
            if device["name"] == name:
                print(device["udid"])
                sys.exit()
raise SystemExit("No supported iPhone simulator was found")
' <<< "$devices")"
PIPE_CAPTURE_IPAD="$(python3 -c '
import json,sys
devices = json.load(sys.stdin)["devices"]
for runtime in reversed(list(devices.values())):
    for device in runtime:
        if "iPad Pro 13-inch" in device["name"]:
            print(device["udid"])
            sys.exit()
raise SystemExit("No supported 13-inch iPad simulator was found")
' <<< "$devices")"
# The simulator uses a demo project and a synthetic buyer in local emulators.
/usr/libexec/PlistBuddy -c "Set :PROJECT_ID $PIPE_CAPTURE_PROJECT" ios/Runner/GoogleService-Info.plist
/usr/libexec/PlistBuddy -c "Set :STORAGE_BUCKET $PIPE_CAPTURE_PROJECT.appspot.com" ios/Runner/GoogleService-Info.plist
/usr/libexec/PlistBuddy -c 'Add :NSAppTransportSecurity dict' ios/Runner/Info.plist
/usr/libexec/PlistBuddy -c 'Add :NSAppTransportSecurity:NSAllowsLocalNetworking bool true' ios/Runner/Info.plist
python3 - <<'PY'
from pathlib import Path
source = Path("lib/main.dart")
code = source.read_text()
assert code.count("  await FlutterFlowTheme.initialize();") == 1
code = "import 'package:firebase_auth/firebase_auth.dart';\n" + code
code = code.replace(
    "  await FlutterFlowTheme.initialize();",
    """  await FirebaseAuth.instance.signInWithEmailAndPassword(
    email: 'buyer.visual@pipebuyer.test',
    password: const String.fromEnvironment('PIPE_CAPTURE_PASSWORD'),
  );
  await FlutterFlowTheme.initialize();""",
)
source.write_text(code)
PY
flutter config --enable-swift-package-manager
flutter pub get
flutter build ios --simulator --debug --no-codesign \
  --dart-define=PIPE_ENV=local \
  --dart-define=PIPE_APP_CHECK_REQUIRED=false \
  --dart-define=PIPE_PUBLIC_SUPPORT_EMAIL=support@pipebuyer.com \
  --dart-define="PIPE_CAPTURE_PASSWORD=$PIPE_CAPTURE_PASSWORD"
test -d build/ios/iphonesimulator/Runner.app

npm ci --prefix firebase/functions --no-audit --no-fund
npm install --global firebase-tools@15.25.0 --no-audit --no-fund
node --input-type=module <<'JS'
import fs from 'node:fs';
const source = JSON.parse(fs.readFileSync('firebase.json', 'utf8'));
fs.writeFileSync('.store-screenshot-firebase.json', JSON.stringify({
  firestore: source.firestore,
  storage: source.storage,
  emulators: {
    auth: {port: 9099},
    firestore: {port: 8080},
    storage: {port: 9199},
    ui: {enabled: false},
  },
}));
JS
firebase emulators:exec --config .store-screenshot-firebase.json \
  --project "$PIPE_CAPTURE_PROJECT" --only auth,firestore,storage \
  'bash tool/capture-ios-store-screenshots.sh capture'
