#!/usr/bin/env bash
# Make a disposable local Mac executable for the native Vision check.
set -euo pipefail
cd "$(dirname "$0")"
package=$(mktemp -d "${TMPDIR:-/tmp}/barcode-check.XXXXXXXX")
mkdir -p "$package/Sources/BarcodeCheck"
cp BarcodeCheck.swift ../../../../../App/CameraReader.swift \
    ../../../../../App/Core/{ProductObservation,PracticeProfiles}.swift "$package/Sources/BarcodeCheck/"
cat > "$package/Package.swift" <<'PACKAGE'
// swift-tools-version: 6.2
import PackageDescription
let package = Package(name: "BarcodeCheck", platforms: [.macOS(.v26)],
                       targets: [.executableTarget(name: "BarcodeCheck")])
PACKAGE
echo "$package/Package.swift"
