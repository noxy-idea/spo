#!/usr/bin/env bash
# CI を使わずにローカルでビルドして実機に入れる
set -euo pipefail
cd "$(dirname "$0")/.."
./gradlew :app:assembleDebug --no-daemon
adb install -r -d app/build/outputs/apk/debug/app-debug.apk
adb shell am force-stop com.spotify.music
echo "再インストール済み。Spotify を起動して確認"
