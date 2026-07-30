#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
DEVELOPER_DIR_PATH="$(xcode-select -p)"
FRAMEWORKS="${DEVELOPER_DIR_PATH}/Library/Developer/Frameworks"
INTEROP="${DEVELOPER_DIR_PATH}/Library/Developer/usr/lib"

if [[ -d "${FRAMEWORKS}/Testing.framework" && -d "${INTEROP}" ]]; then
  swift test --package-path "${PROJECT_DIR}" \
    -Xswiftc -F -Xswiftc "${FRAMEWORKS}" \
    -Xlinker "-F${FRAMEWORKS}" \
    -Xlinker -rpath -Xlinker "${FRAMEWORKS}" \
    -Xlinker -rpath -Xlinker "${INTEROP}"
else
  swift test --package-path "${PROJECT_DIR}"
fi
