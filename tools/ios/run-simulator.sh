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
system_log="$out/system.log"
children=()
limited() { perl -e 'alarm shift; exec @ARGV' "$@"; } # seconds, command...: macOS has no timeout command
finish() {
  for child in ${children[@]+"${children[@]}"}; do kill "$child" 2> /dev/null || true; done
  limited 60 xcrun simctl shutdown "$udid" > /dev/null 2>&1 || true
  # Crash reports of simulator apps are written on the host.
  find "$HOME/Library/Logs/DiagnosticReports" /Library/Logs/DiagnosticReports -name "$process*" -newer "$out/started" -exec cp {} "$out/" \; 2> /dev/null || true
}
trap finish EXIT
touch "$out/started"

# The app is alive when launchd lists it with a process number, not only by name.
alive() { [[ "$(xcrun simctl spawn "$udid" launchctl list | awk -v app="UIKitApplication:$bundle" 'index($3, app) == 1 && $1 ~ /^[0-9]+$/ { print "yes" }')" == yes* ]]; }
fail() { echo "FAIL  $1"; echo '--- app log (end)'; tail -40 "$app_log" 2> /dev/null || true; exit 1; }

xcrun simctl boot "$udid"
xcrun simctl bootstatus "$udid" -b > "$out/boot.log"
xcrun simctl install "$udid" "$app"
xcrun simctl get_app_container "$udid" "$bundle" app
# Godot writes to the system log on iOS. It is recorded from before the start, and also mirrored to the console.
xcrun simctl spawn "$udid" log stream --style compact --predicate "process == \"$process\" AND (sender == \"$process\" OR sender == \"$process.debug.dylib\")" > "$system_log" 2>&1 &
children+=($!)
sleep 3

# Starts the app, with extra arguments for Godot if given, and waits for the start screen. Returns 1 with the reason in
# "problem" if it does not appear or does not stay.
start() {
  local launcher launched=$SECONDS running=
  problem=
  shown=
  SIMCTL_CHILD_OS_ACTIVITY_DT_MODE=enable xcrun simctl launch --console-pty "$udid" "$bundle" "$@" > "$app_log" 2>&1 &
  launcher=$!
  children+=("$launcher")
  # Green runs took up to 344 s. Three starts of this length must fit into the time limit of the step in ios.yml.
  while ((SECONDS - launched < 720)); do
    sleep 5
    xcrun simctl io "$udid" screenshot "$out/screen.png" > /dev/null 2>&1 || continue
    # The first pictures show the launch screen; keep one as evidence of it.
    [[ -e "$out/launch.png" ]] || cp "$out/screen.png" "$out/launch.png"
    "$reader" "$out/screen.png" > "$out/screen-text.txt"
    if grep -Eiq "$expected" "$out/screen-text.txt"; then shown=$((SECONDS - launched)); break; fi
    # A simulator that has just booted can take a minute to start the app, so "not running yet" is not a failure.
    if alive; then running=yes
    elif [[ -n "$running" ]]; then problem='the app stopped before the start screen appeared'; return 1
    elif ! kill -0 "$launcher" 2> /dev/null; then problem='the app ended before the start screen appeared'; return 1; fi
  done
  if [[ -z "$shown" ]]; then
    problem="the start screen did not appear; the screen reads: $(tr '\n' '|' < "$out/screen-text.txt")"
    return 1
  fi
  echo "ok    start screen seen $shown s after the launch command (slow software drawing on a shared Mac)"
  sleep 15
  alive || { problem='the app stopped after the start screen appeared'; return 1; }
  xcrun simctl io "$udid" screenshot "$out/screen.png" > /dev/null 2>&1
  echo 'ok    still running 15 s later'
}

# Waits for the game's own answer about the saves. The screen cannot tell when it is due: on a second launch iOS first
# shows a picture of the previous one, seconds before the engine starts.
saves_verified() { # write|read
  for ((waited = 0; waited < 180; waited += 5)); do
    if grep -q "WOTLC both slots verified $1" "$app_log" "$system_log"; then return 0; fi
    if grep -q 'restart check failed' "$app_log" "$system_log"; then problem='the game reports a wrong save'; return 1; fi
    alive || { problem='the app stopped'; return 1; }
    sleep 5
  done
  problem='the game gave no answer within 180 s'
  return 1
}

# Ends the app and its launcher, so that nothing of the first start is seen as the second.
stop() {
  limited 60 xcrun simctl terminate "$udid" "$bundle" > /dev/null 2>&1 || true
  kill "${children[${#children[@]}-1]}" 2> /dev/null || true
  for _ in 1 2 3 4 5 6; do
    alive || return 0
    sleep 5
  done
  fail 'the app of the first start could not be ended'
}

# The runners have no sound hardware. Probably the simulator's sound service sometimes does not answer, and Apple's sound
# library then ends the app with this message. Only in that case the app is started once more without sound, and the
# result and a warning on the run's page say so.
export SIMCTL_CHILD_WOTLC_SAVE_CHECK=write
sound=on
if ! start; then
  if grep -q 'RPC timeout. Apparently deadlocked. Aborting now' "$app_log"; then
    echo "::warning title=$family simulator started without sound::$name: $problem. Probably the simulator's sound service did not answer. The app is started once more without sound. If this appears in every run, look for a fault in the app's sound."
    cp "$app_log" "$out/app-console-with-sound.log"
    stop
    sound=off
    start --audio-driver Dummy || fail "$problem"
  else
    fail "$problem"
  fi
fi

# Terminate the native process before testing recovery. Each launch checks
# both files against distinct full campaign snapshots, including the handoff.
saves_verified write || fail "the simulator did not commit both saves: $problem"
stop
mv "$app_log" "$out/first-launch.log"
cp "$out/screen.png" "$out/first-launch.png"
export SIMCTL_CHILD_WOTLC_SAVE_CHECK=read
start --audio-driver Dummy || fail "$problem"
saves_verified read || fail "the saves were not verified after app termination: $problem"
# The start screen seen above may have been that picture, so look again now that the engine runs.
# It is drawn up to 110 s after the saves are verified.
drawn=
for ((waited = 0; waited < 240; waited += 5)); do
  sleep 5
  alive || fail 'the app stopped after the saves were verified'
  xcrun simctl io "$udid" screenshot "$out/screen.png" > /dev/null 2>&1 || continue
  "$reader" "$out/screen.png" > "$out/screen-text.txt" || continue
  if grep -Eiq "$expected" "$out/screen-text.txt"; then drawn=yes; break; fi
done
[[ -n "$drawn" ]] || fail 'the start screen did not return after the second launch'
echo 'ok    both campaign slots restored after app termination'

# Without Godot's own first line the log is not Godot's, and finding no error in it would prove nothing.
cat "$out/first-launch.log" "$app_log" "$system_log" > "$out/all.log"
grep -Eq 'Godot Engine v[0-9]' "$out/all.log" || fail 'the log does not contain the output of Godot'
if grep -Eq 'SCRIPT ERROR|SHADER ERROR|Program crashed|handle_crash' "$out/all.log"; then
  grep -E -A3 'SCRIPT ERROR|SHADER ERROR|Program crashed|handle_crash' "$out/all.log" | head -20
  fail 'the log has a script error or crash'
fi
echo "ok    Godot's log has no script error or crash; other engine errors: $(grep -c ':ERROR\] ' "$system_log" || true)"
grep -Eo ':ERROR\] .*' "$system_log" | sort -u | head -5 || true
grep -Eo 'Godot Engine v.*|OpenGL API.*' "$out/all.log" | sort -u | head -4 || true
rm "$out/all.log"
jq -n --arg device "$name" --arg ios "$runtime" --argjson seconds "$shown" --arg sound "$sound" --rawfile text "$out/screen-text.txt" \
  '{device: $device, ios: $ios, simulator: true, sound: $sound, start_screen_seen_after_seconds: $seconds, screen_text: ($text | split("\n") | map(select(. != "")))}' > "$out/result.json"
