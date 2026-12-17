#!/usr/bin/env bash
# Vloží zkompilovanou watchOS aplikaci do bundlu iOS aplikace (slozka Watch/).
set -euo pipefail

WATCH_NAME="OsaWatch.app"

if [ "${PLATFORM_NAME:-}" != "iphoneos" ] && [ "${PLATFORM_NAME:-}" != "iphonesimulator" ]; then
  exit 0
fi

DEST_DIR="${TARGET_BUILD_DIR}/${CONTENTS_FOLDER_PATH}/Watch"
DEST="${DEST_DIR}/${WATCH_NAME}"

CANDIDATES=(
  "${OBJROOT:-}/UninstalledProducts/watchos/${WATCH_NAME}"
  "${SYMROOT:-}/${CONFIGURATION}-watchos/${WATCH_NAME}"
  "${TARGET_BUILD_DIR}/../${CONFIGURATION}-watchos/${WATCH_NAME}"
  "${BUILT_PRODUCTS_DIR}/${WATCH_NAME}"
)

SRC=""
# Watch target se muze dopocitavat paralelne, chvili pockame.
for _ in $(seq 1 30); do
  for candidate in "${CANDIDATES[@]}"; do
    if [ -d "${candidate}" ]; then
      SRC="${candidate}"
      break 2
    fi
  done
  sleep 1
done

if [ -z "${SRC}" ]; then
  for root in "${SYMROOT:-}" "${OBJROOT:-}" "$(dirname "${TARGET_BUILD_DIR}")"; do
    [ -n "${root}" ] || continue
    found="$(find "${root}" -maxdepth 4 -name "${WATCH_NAME}" -type d 2>/dev/null | head -n 1)"
    if [ -n "${found}" ]; then
      SRC="${found}"
      break
    fi
  done
fi

if [ -z "${SRC}" ]; then
  echo "warning: ${WATCH_NAME} nenalezena, preskakuji vlozeni do aplikace"
  exit 0
fi

# SYMROOT obsahuje symlink, rozbalime ho na realnou cestu.
if [ -L "${SRC}" ]; then
  SRC="$(cd "$(dirname "${SRC}")" && pwd -P)/$(basename "${SRC}")"
fi

mkdir -p "${DEST_DIR}"
rm -rf "${DEST}"
cp -R "${SRC}" "${DEST}"
echo "Watch app vlozena: ${DEST}"
