#!/bin/zsh
#
# Captures App Store screenshots with sample people (no real contacts).
#
#   Tools/Screenshots/capture.sh                       # 6.9" iPhone (what App Store Connect needs)
#   Tools/Screenshots/capture.sh "iPhone 17 Pro"       # any other Simulator, by name or UDID
#   LANG_CODE=es Tools/Screenshots/capture.sh          # Spanish screenshots
#
# Builds the Debug app, boots the Simulator, sets a clean 9:41 status bar, and opens each
# screen with the debug-only `-DemoData YES -DemoScreen <name>` launch arguments.
# Output: AppStore/Screenshots/<device>/<lang>/NN-<screen>.png
#
set -euo pipefail

DEVICE="${1:-iPhone 18 Pro Max}"
LANG_CODE="${LANG_CODE:-en}"
ROOT="${0:A:h:h:h}"
DERIVED="${TMPDIR:-/tmp}/birthday-screenshots-build"
BUNDLE_ID="SergioArcila.Birthday"
SCREENS=(upcoming person calendar missing settings)

case "$LANG_CODE" in
  es) LOCALE="es_MX" ;;
  *)  LOCALE="en_US" ;;
esac

# Resolve a name to a UDID (an UDID passes straight through).
UDID=$(xcrun simctl list devices available | grep -F "$DEVICE (" | head -1 | grep -oE '[0-9A-F-]{36}' || true)
[[ -z "$UDID" && "$DEVICE" =~ ^[0-9A-F-]{36}$ ]] && UDID="$DEVICE"
if [[ -z "$UDID" ]]; then
  echo "No available Simulator named \"$DEVICE\". Create one in Xcode → Window → Devices and Simulators." >&2
  exit 1
fi
NAME=$(xcrun simctl list devices | grep -F "$UDID" | sed -E 's/^ *(.*) \([0-9A-F-]{36}\).*/\1/' | head -1)
OUT="$ROOT/AppStore/Screenshots/${NAME// /-}/$LANG_CODE"
mkdir -p "$OUT"

echo "▸ Building for $NAME…"
xcodebuild -project "$ROOT/Birthday.xcodeproj" -scheme Birthday -configuration Debug \
  -destination "id=$UDID" -derivedDataPath "$DERIVED" build -quiet

xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl install "$UDID" "$DERIVED/Build/Products/Debug-iphonesimulator/Birthday.app"
xcrun simctl ui "$UDID" appearance light
xcrun simctl status_bar "$UDID" override --time "9:41" --dataNetwork wifi --wifiMode active \
  --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100
# Demo mode never asks; this just keeps a first-launch prompt from covering the screen.
xcrun simctl privacy "$UDID" grant contacts "$BUNDLE_ID" 2>/dev/null || true

i=1
for screen in $SCREENS; do
  xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
  xcrun simctl launch "$UDID" "$BUNDLE_ID" -DemoData YES -DemoScreen "$screen" \
    -AppleLanguages "($LANG_CODE)" -AppleLocale "$LOCALE" >/dev/null
  sleep 4
  file="$OUT/$(printf %02d $i)-$screen.png"
  xcrun simctl io "$UDID" screenshot --type=png "$file" >/dev/null 2>&1
  echo "  ✓ $file"
  i=$((i + 1))
done

xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
xcrun simctl status_bar "$UDID" clear
echo "Done. Screenshots are in $OUT"
echo "Tip: for a widget screenshot, add the widget on the Home Screen after this run (it shows the sample people), then press ⌘S in Simulator."
