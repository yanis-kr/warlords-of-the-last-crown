#!/bin/bash
# Boots a simulator, installs and starts the app, and proves that the start screen appeared: its text is read from a
# screenshot, the process is still alive afterwards, and the log has no script error or crash.
# Run on macOS: tools/ios/run-simulator.sh <path to .app> <iPhone|iPad> <evidence folder> <read-screen binary>
# EXPECT_TEXT (environment) is the pattern that identifies the start screen.
set -euo pipefail

app=$1
family=$2
out=$3
reader=$4
expected=${EXPECT_TEXT:-'New Campaign|Tutorial|How to Play'}
mkdir -p "$out"
bundle=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Info.plist")
process=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Info.plist")

# The newest iOS runtime that has a device of this family, and its first such device.
read -r udid runtime name < <(xcrun simctl list devices available -j | jq -r --arg family "$family" '
  [.devices | to_entries[] | select(.key | test("SimRuntime.iOS-"))
    | (.key | capture("iOS-(?<v>[0-9-]+)$").v) as $version
    | .value[] | select(.name | startswith($family))
    | {udid, name, version: ($version | split("-") | map(tonumber))}]
  | sort_by(.version) | group_by(.version) | last | .[0] // empty
  | "\(.udid) \(.version | map(tostring) | join(".")) \(.name)"') || true
[[ -n "${udid:-}" ]] || { echo "FAIL  no available $family simulator"; exit 1; }
echo "Simulator: $name, iOS $runtime"

app_log="$out/app-console.log"
launcher=
finish() {
  xcrun simctl spawn "$udid" log show --last 10m --style compact --predicate "process == \"$process\"" > "$out/system.log" 2>&1 || true
  xcrun simctl shutdown "$udid" > /dev/null 2>&1 || true
  [[ -z "$launcher" ]] || kill "$launcher" 2> /dev/null || true
  # Crash reports of simulator apps are written on the host.
  find "$HOME/Library/Logs/DiagnosticReports" -name "$process*" -newer "$out/started" -exec cp {} "$out/" \; 2> /dev/null || true
}
trap finish EXIT
touch "$out/started"

alive() { [[ "$(xcrun simctl spawn "$udid" launchctl list)" == *"UIKitApplication:$bundle"* ]]; }
fail() { echo "FAIL  $1"; echo '--- app log (end)'; tail -40 "$app_log" 2> /dev/null || true; exit 1; }

xcrun simctl boot "$udid"
xcrun simctl bootstatus "$udid" -b > "$out/boot.log"
xcrun simctl install "$udid" "$app"
xcrun simctl get_app_container "$udid" "$bundle" app
xcrun simctl launch --console-pty "$udid" "$bundle" > "$app_log" 2>&1 &
launcher=$!

shown=
for attempt in $(seq 1 40); do
  sleep 5
  xcrun simctl io "$udid" screenshot "$out/screen.png" > /dev/null 2>&1 || continue
  # The first pictures show the launch screen; keep one as evidence of it.
  [[ -e "$out/launch.png" ]] || cp "$out/screen.png" "$out/launch.png"
  "$reader" "$out/screen.png" > "$out/screen-text.txt"
  if grep -Eiq "$expected" "$out/screen-text.txt"; then shown=$((attempt * 5)); break; fi
  if ((attempt > 2)) && ! alive; then fail 'the app stopped before the start screen appeared'; fi
done
[[ -n "$shown" ]] || fail "the start screen did not appear; the screen reads: $(tr '\n' '|' < "$out/screen-text.txt")"
echo "ok    start screen after about $shown s"

sleep 15
alive || fail 'the app stopped after the start screen appeared'
xcrun simctl io "$udid" screenshot "$out/screen.png" > /dev/null 2>&1
echo 'ok    still running 15 s later'

if grep -Eq 'SCRIPT ERROR|Program crashed|handle_crash' "$app_log"; then fail 'the log has a script error or crash'; fi
echo "ok    no script error or crash; engine errors in the log: $(grep -cE '(^|[^A-Z])ERROR:' "$app_log" || true)"
grep -E 'Godot Engine|OpenGL|Metal' "$app_log" | head -3 || true
jq -n --arg device "$name" --arg ios "$runtime" --argjson seconds "$shown" --rawfile text "$out/screen-text.txt" \
  '{device: $device, ios: $ios, simulator: true, seconds_to_start_screen: $seconds, screen_text: ($text | split("\n") | map(select(. != "")))}' > "$out/result.json"
