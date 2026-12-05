#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
./gradlew :app:assembleDebug --no-daemon
adb uninstall com.eevee.android || true
adb install app/build/outputs/apk/debug/app-debug.apk
adb shell am force-stop com.spotify.music
echo "入れ替え完了。Vector でモジュールを再度有効化し、スコープに Spotify を入れてから起動"
