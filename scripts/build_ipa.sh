#!/usr/bin/env bash
# Zabalí .xcarchive do nepodepsaného .ipa (Payload/Osa.app).
set -euo pipefail

ARCHIVE="${1:-build/Osa.xcarchive}"
OUTPUT="${2:-build/Osa-1.0-beta1.ipa}"
APP="$(find "${ARCHIVE}/Products/Applications" -maxdepth 1 -type d -name '*.app' 2>/dev/null | head -n 1)"

if [ -z "${APP}" ] || [ ! -d "${APP}" ]; then
  echo "error: v ${ARCHIVE}/Products/Applications není žádná .app. Nejdřív spusť xcodebuild archive." >&2
  exit 1
fi

WORK_DIR="$(dirname "${OUTPUT}")/ipa-work"
rm -rf "${WORK_DIR}"
mkdir -p "${WORK_DIR}/Payload"
cp -R "${APP}" "${WORK_DIR}/Payload/"

python3 - "${WORK_DIR}" "${OUTPUT}" <<'PY'
import os
import sys
import zipfile

work_dir, output = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED) as archive:
    for root, _, files in os.walk(work_dir):
        for name in files:
            full = os.path.join(root, name)
            if not os.path.isfile(full):
                continue
            archive.write(full, os.path.relpath(full, work_dir))
print("IPA:", output, os.path.getsize(output), "bytes")
PY

rm -rf "${WORK_DIR}"
