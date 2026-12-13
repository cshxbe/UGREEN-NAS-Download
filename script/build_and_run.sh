#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-run}"
if [ "$#" -gt 0 ]; then shift; fi
case "$mode" in run|--build-only|--verify|--debug|--logs|--telemetry) ;; *) echo 'Usage: build_and_run.sh [run|--build-only|--verify|--debug|--logs|--telemetry] [Xcode build settings...]' >&2; exit 2;; esac
app_name='UGREEN NAS Download'
configuration="${UGREEN_BUILD_CONFIGURATION:-Debug}"
app="$(pwd)/build/DerivedData/Build/Products/$configuration/$app_name.app"
if [ "$mode" != --build-only ]; then pkill -x "$app_name" >/dev/null 2>&1 || true; fi
xcodebuild -project "Xcode/$app_name/$app_name.xcodeproj" -scheme "$app_name" -configuration "$configuration" -derivedDataPath build/DerivedData "$@" build
if [ "$mode" = --build-only ]; then exit 0; fi
if [ "$mode" = --debug ]; then exec lldb -- "$app/Contents/MacOS/$app_name"; fi
/usr/bin/open "$app"
case "$mode" in
 --verify) sleep 1; pgrep -x "$app_name" >/dev/null;;
 --logs) exec /usr/bin/log stream --info --style compact --predicate 'process == "UGREEN NAS Download"';;
 --telemetry) exec /usr/bin/log stream --info --style compact --predicate 'subsystem == "com.example.UGREENNASDownload"';;
esac
