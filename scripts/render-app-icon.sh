#!/usr/bin/env bash
# Renders the vector app icon (AppIcon/AppIconView.swift) to 1024px PNGs and
# installs them in Assets.xcassets/AppIcon.appiconset as light, dark and tinted.
# Run after changing the icon's art. Uses the screenshot script's build.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEVICE_NAME="${DEVICE_NAME:-iPhone 18 Pro}"
RUNTIME="${RUNTIME:-iOS 27}"
BUNDLE_ID="co.uk.rickbrown.whack-a-mole"
ICONSET="$ROOT/whack-a-mole/Assets.xcassets/AppIcon.appiconset"
EXPORT="$(mktemp -d)/icon-export"

"$ROOT/scripts/screenshots.sh" icon >/dev/null
DEVICE_ID="$(xcrun simctl list devices available \
  | awk -v rt="-- $RUNTIME" -v name="$DEVICE_NAME" '
      index($0, "-- ") == 1 { in_rt = (index($0, rt) == 1); next }
      in_rt && index($0, "    " name " (") == 1 { match($0, /\([0-9A-F-]{36}\)/); print substr($0, RSTART + 1, RLENGTH - 2); exit }')"

xcrun simctl terminate "$DEVICE_ID" "$BUNDLE_ID" 2>/dev/null || true
SIMCTL_CHILD_DEBUG_SCREEN=icon SIMCTL_CHILD_DEBUG_ICON_EXPORT="$EXPORT" \
  xcrun simctl launch "$DEVICE_ID" "$BUNDLE_ID" >/dev/null

for _ in $(seq 1 30); do
  [ "$(ls "$EXPORT" 2>/dev/null | wc -l | tr -d ' ')" = "3" ] && break
  sleep 0.5
done
sleep 0.5

for variant in light dark tinted; do
  file="$EXPORT/AppIcon-$variant.png"
  [ -f "$file" ] || { echo "Missing $file" >&2; exit 1; }
  cp "$file" "$ICONSET/"
  echo "$ICONSET/AppIcon-$variant.png ($(sips -g pixelWidth -g hasAlpha "$file" | awk '/pixelWidth|hasAlpha/ {printf "%s ", $2}'))"
done
