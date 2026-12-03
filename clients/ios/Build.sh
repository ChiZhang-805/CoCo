#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
action="${1:-build}"
destination="${COCO_DESTINATION:-generic/platform=iOS Simulator}"
xcodebuild -project CoCo.xcodeproj -scheme CoCo -configuration Debug \
  -destination "$destination" -derivedDataPath Build/DerivedData \
  CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY="-" "$action"
