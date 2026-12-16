#!/bin/bash
# From apps/InventoryBots. Offline synthetic fixtures only. No physical deployment.
set -euo pipefail
rec=$(dirname "$0")
tmp=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$tmp/cache"
echo "Scratch directory $tmp"
xcodebuild -version
swift --version
python3 "$rec/check-label.py"
swift test -j 1 --disable-sandbox
# Include the actual host notification declaration in this isolated Swift 6 check.
{ echo 'import Foundation'; sed -n '/^extension Notification.Name {/,/^}/p' App/InventoryBots.swift; } > "$tmp/Notice.swift"
swiftc -swift-version 6 -Xfrontend -disable-sandbox -parse-as-library \
    -sdk "$(xcrun --sdk iphoneos --show-sdk-path)" -target arm64-apple-ios26.0 -typecheck \
    App/Core/ProductObservation.swift App/CameraReader.swift App/PhoneProductCamera.swift \
    App/AskCamera.swift "$tmp/Notice.swift"
for platform in iOS "iOS Simulator" macOS; do
    xcodebuild -project InventoryBots.xcodeproj -scheme InventoryBots -configuration Debug \
        -destination "generic/platform=$platform" -derivedDataPath "$tmp/$platform" \
        CODE_SIGNING_ALLOWED=NO OTHER_SWIFT_FLAGS="-Xfrontend -disable-sandbox" -jobs 2 build
done
plutil -extract NSCameraUsageDescription raw "$tmp/iOS/Build/Products/Debug-iphoneos/InventoryBots.app/Info.plist"
# Device services must be available for Vision. A nonzero result is not a pass.
swiftc -swift-version 6 -parse-as-library -D CAMERA_FIXTURE_CHECKS \
    App/Core/ProductObservation.swift App/CameraReader.swift "$rec/ReaderCheck.swift" -o "$tmp/check"
"$tmp/check"
