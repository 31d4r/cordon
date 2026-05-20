#!/bin/bash
set -euo pipefail

OUTPUT_DIR="${1:?usage: install-engine.sh <output-dir>}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PREBUILT="${SCRIPT_DIR}/prebuilt/cordon-engine"
TARGET="${OUTPUT_DIR}/cordon-engine"

mkdir -p "$OUTPUT_DIR"

if [[ ! -x "$PREBUILT" ]]; then
  echo "error: cordon-engine not found at ${PREBUILT}" >&2
  echo "Restore Engine/prebuilt/cordon-engine from the repository." >&2
  exit 1
fi

cp "$PREBUILT" "$TARGET"
chmod +x "$TARGET"

if [[ "${CODE_SIGNING_ALLOWED:-}" == "YES" && -n "${EXPANDED_CODE_SIGN_IDENTITY:-}" && "${EXPANDED_CODE_SIGN_IDENTITY}" != "-" ]]; then
  /usr/bin/codesign --force --sign "${EXPANDED_CODE_SIGN_IDENTITY}" --options runtime --timestamp "$TARGET"
  echo "signed cordon-engine with hardened runtime"
else
  echo "installed cordon-engine (unsigned)"
fi
