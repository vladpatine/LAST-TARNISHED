#!/usr/bin/env bash
set -euo pipefail
root=$(pwd)
temp=${RUNNER_TEMP:-/tmp}/last-tarnished-godot
mkdir -p "$temp"
export XDG_DATA_HOME="$temp/data" XDG_CONFIG_HOME="$temp/config" XDG_CACHE_HOME="$temp/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
version=4.7.2
url="https://github.com/godotengine/godot-builds/releases/download/$version-stable"
editor="Godot_v$version-stable_linux.x86_64"
templates="Godot_v$version-stable_export_templates.tpz"
get() {
  local file="$1" hash="$2"
  curl -fsSL --retry 3 "$url/$file" -o "$temp/$file"
  printf '%s  %s\n' "$hash" "$temp/$file" | sha512sum -c -
}
install_editor() {
  get "$editor.zip" 9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65
  unzip -qo "$temp/$editor.zip" -d "$temp"
}
g="$temp/$editor"
logrun() {
  local log="$1"; shift
  "$g" --headless --path "$root" "$@" 2>&1 | tee "$temp/$log"
  if grep -Eq 'SCRIPT ERROR|Parse Error|^ERROR:' "$temp/$log"; then return 1; fi
}
case "${1:-}" in
  editor) install_editor ;;
  templates)
    install_editor
    get "$templates" ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079
    unzip -qo "$temp/$templates" -d "$temp/template-extraction"
    mkdir -p "$XDG_DATA_HOME/godot/export_templates/$version.stable"
    cp -a "$temp/template-extraction/templates/." "$XDG_DATA_HOME/godot/export_templates/$version.stable/"
    ;;
  check)
    logrun import.log --editor --import
    logrun smoke.log --quit-after 120 --fixed-fps 60
    if test -r tests/audio0313_loops.gd; then
      "$g" --headless --path "$root" --script res://tests/audio0313_loops.gd 2>&1 | tee "$temp/audio-loops.log"
      grep -Fx 'SAFE_WAV_LOOPS=12' "$temp/audio-loops.log"
      ! grep -Eq 'SCRIPT ERROR|Parse Error|^ERROR:' "$temp/audio-loops.log"
    fi
    ;;
  windows)
    logrun import.log --editor --import
    mkdir -p build/windows
    logrun windows.log --export-debug 'Windows PC' "$root/build/windows/LAST_TARNISHED.exe"
    test -s build/windows/LAST_TARNISHED.exe
    test -s build/windows/LAST_TARNISHED.pck
    ;;
  android)
    sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:?Android SDK required}}
    java=${JAVA_HOME:?JDK required}
    mkdir -p "$XDG_CONFIG_HOME/godot" build/android
    cat > "$XDG_CONFIG_HOME/godot/editor_settings-4.7.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$sdk"
export/android/java_sdk_path = "$java"
SETTINGS
    export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$temp/ci-debug.keystore"
    export GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey
    export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="$(openssl rand -hex 16)"
    keytool -genkeypair -keystore "$GODOT_ANDROID_KEYSTORE_DEBUG_PATH" -storepass:env GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD -keypass:env GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD \
      -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 3650 -dname 'CN=Temporary CI Debug' -noprompt
    cp export_presets.cfg "$temp/export-presets.original"
    trap 'cp "$temp/export-presets.original" "$root/export_presets.cfg"' EXIT
    # The committed project may already include an Android preset. Pick an unused index.
    index=$(python3 -c 'import re; from pathlib import Path; n = [int(i) for i in re.findall(r"(?m)^\[preset\.(\d+)\]$", Path("export_presets.cfg").read_text())]; print(max(n, default=-1)+1)')
    arm64=true
    x64=false
    package_id=com.lasttarnished.cidebug
    if [[ ${LT_ANDROID_CI_ABI:-arm64-v8a} == x86_64 ]]; then
      arm64=false
      x64=true
      package_id=com.lasttarnished.ciemu
    fi
    cat >> export_presets.cfg <<PRESET

[preset.${index}]
name="Android CI"
platform="Android"
runnable=false
export_filter="all_resources"
include_filter="assets/fonts/*-OFL.txt"
exclude_filter="tests/*"
export_path=""

[preset.${index}.options]
gradle_build/use_gradle_build=false
architectures/armeabi-v7a=false
architectures/arm64-v8a=${arm64}
architectures/x86=false
architectures/x86_64=${x64}
package/unique_name="${package_id}"
package/name="LAST TARNISHED CI Debug"
package/signed=true
version/code=1
PRESET
    logrun import.log --editor --import
    logrun android.log --export-debug 'Android CI' "$root/build/android/LAST_TARNISHED-ci-debug.apk"
    test -s build/android/LAST_TARNISHED-ci-debug.apk
    ;;
  *) echo 'Usage: ci-godot.sh editor|templates|check|windows|android' >&2; exit 2 ;;
esac
