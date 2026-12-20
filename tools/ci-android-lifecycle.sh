#!/usr/bin/env bash
set -euo pipefail
apk="${1:?APK path required}"
pkg=com.lasttarnished.ciemu
logs="${2:-$RUNNER_TEMP/lt-android-qa}"
mkdir -p "$logs"
adb install "$apk"
component=$(adb shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER "$pkg" | tr -d '\r' | tail -n 1)
[[ "$component" == "$pkg/"* ]]
process() { adb shell pidof "$pkg" 2>/dev/null | tr -d '\r' || true; }
top_is_game() { adb shell dumpsys activity activities | grep -E 'topResumedActivity|mResumedActivity' | grep -F "$pkg/" >/dev/null; }
log_for() { adb logcat -d -v brief --pid="$1"; }
start() {
  adb shell am start -W -n "$component" | tee "$logs/start-$1.txt"
  grep -Eq 'Status: ok|intent has been delivered' "$logs/start-$1.txt"
  local i
  for i in {1..30}; do
    if top_is_game && [[ -n $(process) ]]; then return 0; fi
    sleep 1
  done
  return 1
}
marker() {
  local id="$1" kind="$2" i line
  for i in {1..35}; do
    [[ $(process) == "$id" ]] || return 1
    line=$(log_for "$id" | grep -E "LT_CI $kind( |$)" | tail -n 1 || true)
    if [[ -n "$line" ]]; then printf '%s\n' "$line"; return 0; fi
    sleep 1
  done
  return 1
}
activate_marker() {
  marker "$1" "$2"
  adb shell input keyevent KEYCODE_ENTER
}
steady() {
  local id="$1" samples="$2" i
  for ((i=0; i<samples; i++)); do
    test "$(process)" = "$id"
    top_is_game || return 1
    sleep 3
  done
}
diagnostics() {
  local rc=$? current
  current=$(process)
  if [[ -n "$current" ]]; then log_for "$current" > "$logs/final-app.log" || true; fi
  adb shell dumpsys activity exit-info "$pkg" > "$logs/app-exit.txt" 2>/dev/null || true
  if [[ $rc -eq 0 ]] && grep -E 'APP CRASH|ANR' "$logs/app-exit.txt"; then rc=1; fi
  if [[ $rc -ne 0 ]]; then
    echo "Lifecycle failed (status $rc); app log tail:"
    tail -n 40 "$logs/final-app.log" 2>/dev/null || true
    tail -n 20 "$logs/app-exit.txt" || true
  fi
  exit "$rc"
}
trap diagnostics EXIT
adb shell getprop ro.build.version.sdk
adb shell getprop ro.product.cpu.abi
start cold1
id1=$(process)
marker "$id1" NEW
echo "PASS COLD_1"
activate_marker "$id1" NEW
marker "$id1" PLAYING
file=$(adb shell run-as "$pkg" find files -type f -name last_tarnished_act1_playtest_031.json | tr -d '\r' | head -n 1)
[[ "$file" =~ ^files/[A-Za-z0-9_./-]+$ ]]
adb shell run-as "$pkg" cat "$file" | tr -d '\r' > "$logs/start-save.json"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d.get("checkpoint")=="start",d' "$logs/start-save.json"
steady "$id1" 11
echo "PASS NEW_GAME SAVE=start"
adb shell input keyevent KEYCODE_HOME
sleep 3
if top_is_game; then exit 1; fi
start warm
test "$(process)" = "$id1"
steady "$id1" 3
echo "PASS WARM_RESUME"
log_for "$id1" > "$logs/first-app.log"
adb shell am force-stop "$pkg"
start cold2
id2=$(process)
test "$id1" != "$id2"
activate_marker "$id2" CONTINUE
marker "$id2" RESUMED | grep -E 'LT_CI RESUMED (start|[^ ]+)'
marker "$id2" PLAYING
steady "$id2" 7
log_for "$id2" > "$logs/second-app.log"
if grep -E 'SCRIPT ERROR|Parse Error|FATAL EXCEPTION|SIGSEGV' "$logs/first-app.log" "$logs/second-app.log"; then exit 1; fi
echo "PASS COLD_2 CONTINUE"
echo "PASS NO_APP_CRASH"
