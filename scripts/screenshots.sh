#!/usr/bin/env bash
# Builds the app, installs it on a simulator and captures every DEBUG_SCREEN.
# Usage: scripts/screenshots.sh [screen ...]   (default: all screens)
# Env:   DEVICE_NAME (default "iPhone 18 Pro"), RUNTIME (default "iOS 27")
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEVICE_NAME="${DEVICE_NAME:-iPhone 18 Pro}"
RUNTIME="${RUNTIME:-iOS 27}"
BUNDLE_ID="co.uk.rickbrown.whack-a-mole"
DERIVED="$ROOT/build/DerivedData"
OUT="$ROOT/build/screenshots"
SCREENS=("$@")
if [ ${#SCREENS[@]} -eq 0 ]; then
  SCREENS=(loading menu game gameover)
fi

DEVICE_ID="$(xcrun simctl list devices available \
  | awk -v rt="-- $RUNTIME" -v name="$DEVICE_NAME" '
      index($0, "-- ") == 1 { in_rt = (index($0, rt) == 1); next }
      in_rt && index($0, "    " name " (") == 1 { match($0, /\([0-9A-F-]{36}\)/); print substr($0, RSTART + 1, RLENGTH - 2); exit }')"
if [ -z "$DEVICE_ID" ]; then
  echo "No available simulator named '$DEVICE_NAME' on $RUNTIME" >&2
  exit 1
fi

xcrun simctl boot "$DEVICE_ID" 2>/dev/null || true
xcrun simctl bootstatus "$DEVICE_ID" -b >/dev/null

echo "Building for $DEVICE_NAME ($DEVICE_ID)..."
xcodebuild build -quiet \
  -project "$ROOT/whack-a-mole.xcodeproj" \
  -scheme whack-a-mole \
  -configuration Debug \
  -destination "id=$DEVICE_ID" \
  -derivedDataPath "$DERIVED"

APP="$DERIVED/Build/Products/Debug-iphonesimulator/whack-a-mole.app"
xcrun simctl install "$DEVICE_ID" "$APP"

settle_seconds() {
  case "$1" in
    loading) echo 1.5 ;;
    game) echo 6 ;;
    *) echo 3.5 ;;
  esac
}

mkdir -p "$OUT"
SLUG="$(echo "$DEVICE_NAME" | tr ' ' '-' | tr '[:upper:]' '[:lower:]')"
for screen in "${SCREENS[@]}"; do
  xcrun simctl terminate "$DEVICE_ID" "$BUNDLE_ID" 2>/dev/null || true
  SIMCTL_CHILD_DEBUG_SCREEN="$screen" xcrun simctl launch "$DEVICE_ID" "$BUNDLE_ID" >/dev/null
  sleep "$(settle_seconds "$screen")"
  FILE="$OUT/$SLUG-$screen.png"
  xcrun simctl io "$DEVICE_ID" screenshot --type=png "$FILE" >/dev/null 2>&1
  echo "$FILE"
done
xcrun simctl terminate "$DEVICE_ID" "$BUNDLE_ID" 2>/dev/null || true
