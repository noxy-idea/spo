#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."
fail() { echo "NG: $1"; exit 1; }

[ -f module/src/main/cpp/CMakeLists.txt ] || fail "CMakeLists.txt が無い"
grep -q 'PINE_DIR' module/src/main/cpp/CMakeLists.txt || fail "CMakeLists.txt が未更新"
grep -q 'Fetch pine' .github/workflows/build.yml || fail "workflow に Fetch pine が無い"
[ -f module/src/main/cpp/util/pine_compat.h ] || fail "pine_compat.h が無い"
missing=$(grep -L 'pine_compat.h' module/src/main/cpp/hooks/*.cpp || true)
[ -z "$missing" ] || fail "include 未置換: $missing"

[ -f third_party/pine/pine.h ] || {
  echo "pine を取得します"
  rm -rf third_party/pine && mkdir -p third_party
  git clone --depth 1 https://github.com/canyie/pine third_party/pine
}
[ -f third_party/pine/pine.h ] || fail "pine の取得に失敗"

echo "OK: すべて揃っています"
