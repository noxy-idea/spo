#!/usr/bin/env bash
# 引数なしで pre-fix まで、引数ありでそのタグまで戻す
set -euo pipefail
cd "$(dirname "$0")/.."
TAG="${1:-pre-fix}"
git fetch --tags --force
git reset --hard "$TAG"
git clean -fd
echo "$TAG に戻した。push するなら git push -f origin main"
