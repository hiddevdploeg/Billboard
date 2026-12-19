#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
for platform in "iOS Simulator" "macOS" "macOS,variant=Mac Catalyst" "tvOS Simulator" "visionOS Simulator" "watchOS Simulator"; do
  echo "Building BillboardSample for $platform"
  xcodebuild -quiet -project Example/BillboardSample.xcodeproj -scheme BillboardSample \
    -destination "generic/platform=$platform" -derivedDataPath .build/sample-platforms \
    CODE_SIGNING_ALLOWED=NO build
done
