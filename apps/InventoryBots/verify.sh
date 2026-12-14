#!/bin/bash
# Read-only environment probe. No sign-in, service startup or package installs.
set -eu
sw_vers
test "$(uname -m)" = arm64
xcodebuild -version
xcodebuild -checkFirstLaunchStatus
major=$(xcodebuild -version | awk '/^Xcode / {split($2,a,"."); print a[1]}')
test "$major" -ge 27
xcrun swift --version
for sdk in macosx iphoneos iphonesimulator; do
  path=$(xcrun --sdk "$sdk" --show-sdk-path)
  echo "$sdk $(xcrun --sdk "$sdk" --show-sdk-version)"
  for framework in FoundationModels SwiftData SwiftUI EventKit UserNotifications; do
    test -d "$path/System/Library/Frameworks/$framework.framework" || {
      echo "Missing $framework on $sdk" >&2
      exit 1
    }
  done
done
if ! xcrun simctl list devices available 2>/dev/null | grep -E 'iPhone.*\((Booted|Shutdown)\)'; then
  echo 'No reachable iPhone simulator. Check runtimes and CoreSimulator access.'
fi
command -v ollama || echo 'Optional local model runner unavailable'
echo 'SDK checks passed. Signing, hardware, permissions and model readiness require runtime checks.'
