#!/usr/bin/env bash
# Vloží zkompilovanou watchOS aplikaci do bundlu iOS aplikace (slozka Watch/).
set -euo pipefail

WATCH_NAME="OsaWatch.app"

if [ "${PLATFORM_NAME:-}" != "iphoneos" ] && [ "${PLATFORM_NAME:-}" != "iphonesimulator" ]; then
  exit 0
fi

DEST_DIR="${TARGET_BUILD_DIR}/${CONTENTS_FOLDER_PATH}/Watch"
DEST="${DEST_DIR}/${WATCH_NAME}"

SRC=""
for candidate in \
  "${TARGET_BUILD_DIR}/../${CONFIGURATION}-watchos/${WATCH_NAME}" \
  "${TARGET_BUILD_DIR}/../${CONFIGURATION}-watchsimulator/${WATCH_NAME}" \
  "${BUILT_PRODUCTS_DIR}/${WATCH_NAME}"; do
  if [ -d "${candidate}" ]; then
    SRC="${candidate}"
    break
  fi
done

if [ -z "${SRC}" ]; then
  SRC="$(find "$(dirname "${TARGET_BUILD_DIR}")" -maxdepth 3 -name "${WATCH_NAME}" -type d 2>/dev/null | head -n 1)"
fi

if [ -z "${SRC}" ]; then
  echo "warning: ${WATCH_NAME} nenalezena, preskakuji vlozeni do aplikace"
  exit 0
fi

mkdir -p "${DEST_DIR}"
rm -rf "${DEST}"
cp -R "${SRC}" "${DEST}"
echo "Watch app vlozena: ${DEST}"
