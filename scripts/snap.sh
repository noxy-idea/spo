#!/usr/bin/env bash
# 現状を known-good として保存する
set -euo pipefail
cd "$(dirname "$0")/.."
git add -A && git commit -m "snapshot $(date +%s)" || true
git tag -f known-good
git push -f origin known-good
echo "known-good を更新した"
