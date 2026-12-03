#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

readonly repository="https://github.com/aimardcr/ArtHook.git"
readonly revision="30fd9239e096c0e05d4745a3e13e456486a0e7c2"
readonly destination="third_party/arthook"

mkdir -p third_party
if [ ! -d "$destination/.git" ]; then
  if [ -e "$destination" ]; then
    echo "Refusing to overwrite non-git path: $destination" >&2
    exit 1
  fi
  git init -q "$destination"
  git -C "$destination" remote add origin "$repository"
fi

if [ "$(git -C "$destination" remote get-url origin)" != "$repository" ]; then
  echo "Unexpected ArtHook remote in $destination" >&2
  exit 1
fi

git -C "$destination" fetch -q --depth 1 origin "$revision"
git -C "$destination" checkout -q --detach FETCH_HEAD
test -f "$destination/CMakeLists.txt"
test -f "$destination/include/arthook/ArtHook.h"
test -f "$destination/LICENSE"
echo "ArtHook revision: $(git -C "$destination" rev-parse --short HEAD)"
