#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
fail() { echo "NG: $1" >&2; exit 1; }

[ -f module/src/main/cpp/CMakeLists.txt ] || fail "CMakeLists.txt が無い"
grep -q 'ARTHOOK_DIR' module/src/main/cpp/CMakeLists.txt || fail "CMakeLists.txt に ARTHOOK_DIR が無い"
[ -f third_party/arthook/CMakeLists.txt ] || fail "ArtHook が未取得です"
[ -f third_party/arthook/include/arthook/ArtHook.h ] || fail "ArtHook API header が無い"
[ -f third_party/arthook/LICENSE ] || fail "ArtHook license が無い"
[ -f module/src/main/cpp/util/arthook_compat.h ] || fail "arthook_compat.h が無い"
missing=$(grep -L 'arthook_compat.h' module/src/main/cpp/hooks/{product_state,ads,track_rows,quality}.cpp || true)
[ -z "$missing" ] || fail "hook adapter 未設定: $missing"
grep -q 'arthook::Initialize' module/src/main/cpp/module.cpp || fail "ArtHook が初期化されていません"
grep -q 'arm64-v8a' module/build.gradle.kts || fail "arm64-v8a ABI が無い"
grep -q 'arm64-v8a' .github/workflows/build.yml || fail "workflow の arm64-v8a package が無い"

echo "OK: ArtHook dependency, API, and ABI are configured"
