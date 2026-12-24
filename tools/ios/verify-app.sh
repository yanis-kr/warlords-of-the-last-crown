#!/bin/bash
# Checks a built .app itself: architecture, platform, identity, orientations, icon, launch screen and game data.
# Run on macOS: tools/ios/verify-app.sh <device|simulator> <path to .app>
# Expected values (environment): EXPECT_BUNDLE_ID, EXPECT_VERSION, EXPECT_BUILD, EXPECT_NAME
set -euo pipefail

kind=$1
app=$2
failures=0

check() { # name, expected, actual
  if [[ "$2" == "$3" ]]; then echo "ok    $1: $3"; else echo "FAIL  $1: expected '$2', found '$3'"; failures=$((failures + 1)); fi
}
plist() { /usr/libexec/PlistBuddy -c "Print :$1" "$app/Info.plist" 2>/dev/null || echo missing; }
list() { plutil -extract "$1" json -o - "$app/Info.plist" 2>/dev/null | jq -r 'sort | join(" ")' || echo missing; }
present() { if [[ -s "$1" ]]; then echo yes; else echo no; fi; }

test -d "$app" || { echo "FAIL  no app at $app"; exit 1; }
binary="$app/$(plist CFBundleExecutable)"
case "$kind" in
  device) architecture=arm64; platform=IOS; supported=iPhoneOS ;;
  simulator) architecture=x86_64; platform=IOSSIMULATOR; supported=iPhoneSimulator ;; # see the simulator job in ios.yml
  *) echo "Unknown kind $kind" >&2; exit 2 ;;
esac

check 'architecture' "$architecture" "$(lipo -archs "$binary")"
check 'binary platform' "$platform" "$(vtool -show-build "$binary" | awk '$1 == "platform" { print $2; exit }')"
check 'plist platform' "$supported" "$(list CFBundleSupportedPlatforms)"
check 'bundle identifier' "$EXPECT_BUNDLE_ID" "$(plist CFBundleIdentifier)"
check 'app name' "$EXPECT_NAME" "$(plist CFBundleDisplayName)"
check 'version' "$EXPECT_VERSION" "$(plist CFBundleShortVersionString)"
check 'build number' "$EXPECT_BUILD" "$(plist CFBundleVersion)"
check 'minimum iOS' 15.0 "$(plist MinimumOSVersion)"
check 'iPhone and iPad' '1 2' "$(list UIDeviceFamily)"
check 'iPhone orientations' UIInterfaceOrientationPortrait "$(list UISupportedInterfaceOrientations)"
check 'iPad orientations' \
  'UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown' \
  "$(list 'UISupportedInterfaceOrientations~ipad')"
check 'launch screen' yes "$(if [[ -e "$app/$(plist UILaunchStoryboardName).storyboardc" ]]; then echo yes; else echo no; fi)"
check 'privacy manifest' yes "$(present "$app/PrivacyInfo.xcprivacy")"
check 'app icon' yes "$(if xcrun assetutil --info "$app/Assets.car" | jq -e 'any(.[]; .Name? == "AppIcon")' > /dev/null; then echo yes; else echo no; fi)"

pack=$(find "$app" -maxdepth 1 -name '*.pck' | head -1)
if [[ -n "$pack" ]]; then
  check 'game data signature' GDPC "$(head -c 4 "$pack")"
  size=$(stat -f %z "$pack")
  check 'game data over 5 MB' yes "$(if ((size > 5000000)); then echo yes; else echo "no, $size bytes"; fi)"
else
  check 'game data' present missing
fi

((failures == 0)) || { echo "$failures checks failed for $app"; exit 1; }
echo "All checks passed for the $kind app"
