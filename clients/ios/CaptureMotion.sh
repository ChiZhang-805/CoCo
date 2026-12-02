#!/bin/bash
set -euo pipefail
DEVICE="$1"
OUTPUT="clients/ios/Build/Motion"
mkdir -p "$OUTPUT"
RECORDER=""
cleanup() {
  if [ -n "$RECORDER" ]; then kill -INT "$RECORDER" 2>/dev/null || true; wait "$RECORDER" || true; fi
  xcrun simctl ui "$DEVICE" appearance light
  xcrun simctl ui "$DEVICE" content_size large
}
trap cleanup EXIT
for mode in light dark sidebar reduced large; do
  xcrun simctl ui "$DEVICE" appearance light
  xcrun simctl ui "$DEVICE" content_size large
  ARGS=(--ui-testing --reset --motion-preview)
  if [ "$mode" = dark ]; then xcrun simctl ui "$DEVICE" appearance dark; fi
  if [ "$mode" = sidebar ]; then ARGS+=(--preview-sidebar); fi
  if [ "$mode" = reduced ]; then ARGS+=(--reduce-motion); fi
  if [ "$mode" = large ]; then xcrun simctl ui "$DEVICE" content_size accessibility-extra-extra-extra-large; fi
  xcrun simctl terminate "$DEVICE" org.coco.ios || true
  xcrun simctl launch "$DEVICE" org.coco.ios "${ARGS[@]}"
  sleep 2
  if [ "$mode" != large ]; then
    xcrun simctl io "$DEVICE" recordVideo --codec=h264 "$OUTPUT/motion-$mode.mp4" > "$OUTPUT/record-$mode.log" 2>&1 &
    RECORDER=$!
  fi
  sleep 2
  xcrun simctl io "$DEVICE" screenshot "$OUTPUT/motion-$mode-a.png"
  sleep 0.7
  xcrun simctl io "$DEVICE" screenshot "$OUTPUT/motion-$mode-b.png"
  sleep 17
  xcrun simctl io "$DEVICE" screenshot "$OUTPUT/motion-$mode-ready.png"
  if [ -n "$RECORDER" ]; then
    kill -INT "$RECORDER"
    wait "$RECORDER"
    RECORDER=""
  fi
done
