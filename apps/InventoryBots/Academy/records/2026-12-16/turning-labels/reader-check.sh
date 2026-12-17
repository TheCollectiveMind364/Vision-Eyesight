#!/usr/bin/env bash
# Make a disposable local Mac executable for the native Vision check.
set -euo pipefail
cd "$(dirname "$0")"
package=$(mktemp -d "${TMPDIR:-/tmp}/label-check.XXXXXXXX")
mkdir -p "$package/Sources/LabelReadCheck"
cp LabelReadCheck.swift ../../../../App/CameraReader.swift \
    ../../../../App/Core/{ProductObservation,PracticeProfiles}.swift "$package/Sources/LabelReadCheck/"
cat > "$package/Package.swift" <<'PACKAGE'
// swift-tools-version: 6.2
import PackageDescription
let package = Package(name: "LabelReadCheck", platforms: [.macOS(.v26)],
                       targets: [.executableTarget(name: "LabelReadCheck")])
PACKAGE
echo "$package/Package.swift"
