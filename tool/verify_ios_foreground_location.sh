#!/usr/bin/env bash
set -euo pipefail

app="${1:?Provide the built .app path}"
plist="$app/Info.plist"

purpose="$(/usr/libexec/PlistBuddy -c 'Print :NSLocationWhenInUseUsageDescription' "$plist")"
[[ -n "$purpose" ]] || { echo 'Missing foreground location purpose.' >&2; exit 1; }

if /usr/libexec/PlistBuddy -c 'Print :UIBackgroundModes' "$plist" 2>/dev/null |
    grep -E '^[[:space:]]*location[[:space:]]*$' >/dev/null; then
  echo 'The app declares the background location mode.' >&2
  exit 1
fi

executable="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$plist")"
binaries=("$app/$executable")
while IFS= read -r -d '' binary; do
  binaries+=("$binary")
done < <(find "$app" -name '*.framework' -type d -print0 |
  while IFS= read -r -d '' framework; do
    name="${framework##*/}"
    printf '%s\0' "$framework/${name%.framework}"
  done)

for binary in "${binaries[@]}"; do
  always_selector="$(LC_ALL=C /usr/bin/strings -a "$binary" |
    awk '$0 == "requestAlwaysAuthorization" { print }')"
  if [[ -n "$always_selector" ]]; then
    echo "Unexpected Always location authorization selector in $binary." >&2
    exit 1
  fi
done
