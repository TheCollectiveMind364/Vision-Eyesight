# iOS Wearables DAT Setup

**Status:** Meta project created. Credentials obtained by Robert (kept local only).

## Required Info.plist keys (template)

Do **not** commit real values. Use local configuration or Xcode build settings.

```xml
<key>MWDAT</key>
<dict>
    <key>AppLinkURLScheme</key>
    <string>https://example.com/wearables</string>
    <key>MetaAppID</key>
    <string>YOUR_META_APP_ID_HERE</string>
    <key>ClientToken</key>
    <string>YOUR_CLIENT_TOKEN_HERE</string>
    <key>TeamID</key>
    <string>$(DEVELOPMENT_TEAM)</string>
</dict>
```

## Current decisions
- Platform: iOS first (Robert has glasses + iPhone)
- Bundle ID suggestion: `com.collectivemind.vision`
- Universal Link placeholder: `https://example.com/wearables` (replace later)
- Team ID: placeholder until Apple Developer Program enrollment
- Glasses arrival: Expected today, Friday, December 11, 2026 (updated from prior ~December 22 estimate)
- Developer Mode: enabled on Meta AI app

## Next implementation steps
1. Create Xcode project (or clone Meta sample).
2. Add Swift package: `https://github.com/meta/meta-wearables-dat-ios`
3. Add the MWDAT keys above (local only).
4. Call `Wearables.configure()` on launch.
5. Wire registration + handleUrl callback.
6. Test with Mock Device Kit first, then physical glasses.

Official guide: https://wearables.developer.meta.com/docs/develop/dat/build-integration-ios/
