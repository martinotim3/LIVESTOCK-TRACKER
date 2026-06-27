#!/usr/bin/env bash
# Usage: ./scripts/pull_hive_android.sh <uid>
# Pulls all Hive box files for the given uid from the connected Android device.
# Requires: adb in PATH, app installed as a debug build.

set -e

PACKAGE="com.example.my_app"
APP_DIR="/data/data/$PACKAGE/app_flutter"
UID_ARG="${1:-}"
OUT_DIR="hive-dump"

if [ -z "$UID_ARG" ]; then
  echo "Usage: $0 <uid>"
  echo "Example: $0 abc123def456"
  exit 1
fi

echo "Checking ADB device..."
adb get-state 1>/dev/null 2>&1 || { echo "ERROR: No ADB device connected."; exit 1; }

mkdir -p "$OUT_DIR"

BOXES=("rabbits" "health_records" "feeding_logs" "weight_records")

for BOX in "${BOXES[@]}"; do
  FILE="${BOX}_${UID_ARG}.hive"
  REMOTE="$APP_DIR/$FILE"
  echo "Pulling $FILE..."
  adb shell run-as "$PACKAGE" cat "$REMOTE" > "$OUT_DIR/$FILE" 2>/dev/null \
    && echo "  -> $OUT_DIR/$FILE" \
    || echo "  -> SKIP (not found — box may not exist for this uid yet)"
done

echo ""
echo "Done. Files saved to ./$OUT_DIR/"
echo "Decode with: dart scripts/decode_hive.dart $OUT_DIR $UID_ARG"
