#!/usr/bin/env bash
# Builds the app, installs it on a simulator and captures every DEBUG_SCREEN.
# Usage: scripts/screenshots.sh [screen ...]   (default: all screens)
#        Screens: loading menu game gameover autoplay gallery characters
#        "autoplay" is a seeded round played by the debug bot (DEBUG_AUTOPLAY).
# Env:   DEVICE_NAME (default "iPhone 18 Pro"), RUNTIME (default "iOS 27"), SEED (autoplay seed, default 42)
#        TEXT_SIZE: a Dynamic Type size such as AccessibilityM or XXXL (default: the device's own).
#        Passed as a launch argument, because `simctl ui content_size` doesn't reach a freshly launched app.
#        LANGUAGE: a language code such as es or fr (default: the device's own), also passed as launch arguments.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEVICE_NAME="${DEVICE_NAME:-iPhone 18 Pro}"
RUNTIME="${RUNTIME:-iOS 27}"
BUNDLE_ID="co.uk.rickbrown.whack-a-mole"
DERIVED="$ROOT/build/DerivedData"
OUT="$ROOT/build/screenshots"
SCREENS=("$@")
if [ ${#SCREENS[@]} -eq 0 ]; then
  SCREENS=(loading menu settings stages shop achievements game endless daily boss paused gameover results autoplay gallery characters lineup icon)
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
    gallery|characters|lineup|icon) echo 2.5 ;;
    game|wideboard) echo 6 ;;
    countdown) echo "${COUNTDOWN_SETTLE:-1.2}" ;;
    results|gameover) echo 7 ;;
    autoplay) echo 9 ;;
    *) echo 3.5 ;;
  esac
}

mkdir -p "$OUT"
SLUG="$(echo "$DEVICE_NAME" | tr ' ' '-' | tr '[:upper:]' '[:lower:]')"
LAUNCH_ARGS=()
if [ -n "${TEXT_SIZE:-}" ]; then
  LAUNCH_ARGS+=(-UIPreferredContentSizeCategoryName "UICTContentSizeCategory$TEXT_SIZE")
  SLUG="$SLUG-text-$(echo "$TEXT_SIZE" | tr '[:upper:]' '[:lower:]')"
fi
if [ -n "${LANGUAGE:-}" ]; then
  LAUNCH_ARGS+=(-AppleLanguages "($LANGUAGE)" -AppleLocale "$LANGUAGE")
  SLUG="$SLUG-$LANGUAGE"
fi
for screen in "${SCREENS[@]}"; do
  xcrun simctl terminate "$DEVICE_ID" "$BUNDLE_ID" 2>/dev/null || true
  if [ "$screen" = "countdown" ]; then
    SIMCTL_CHILD_DEBUG_SCREEN=game xcrun simctl launch "$DEVICE_ID" "$BUNDLE_ID" ${LAUNCH_ARGS[@]+"${LAUNCH_ARGS[@]}"} >/dev/null
  elif [ "$screen" = "autoplay" ]; then
    SIMCTL_CHILD_DEBUG_SCREEN=game SIMCTL_CHILD_DEBUG_AUTOPLAY=1 SIMCTL_CHILD_DEBUG_SEED="${SEED:-42}" \
      xcrun simctl launch "$DEVICE_ID" "$BUNDLE_ID" ${LAUNCH_ARGS[@]+"${LAUNCH_ARGS[@]}"} >/dev/null
  else
    SIMCTL_CHILD_DEBUG_SCREEN="$screen" xcrun simctl launch "$DEVICE_ID" "$BUNDLE_ID" ${LAUNCH_ARGS[@]+"${LAUNCH_ARGS[@]}"} >/dev/null
  fi
  sleep "$(settle_seconds "$screen")"
  FILE="$OUT/$SLUG-$screen.png"
  xcrun simctl io "$DEVICE_ID" screenshot --type=png "$FILE" >/dev/null 2>&1
  echo "$FILE"
done
xcrun simctl terminate "$DEVICE_ID" "$BUNDLE_ID" 2>/dev/null || true
