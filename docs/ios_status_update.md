# iOS Status Update — December 2, 2026

**Updated by:** Robbie (Robert Rudzik)

## Current Status

- iOS app shell (PR #10) is **merged** and running in the simulator.
- App is usable on simulator.
- Apple Personal Team ID obtained: `P6BXM952TY`
- Meta Wearables Developer Center app registration completed with Team ID.
- **Meta DAT Swift package added** (`https://github.com/meta/meta-wearables-dat-ios`) and project still builds/runs cleanly.
- Platform split confirmed:
  - Robbie → iOS (Mac + iPhone + glasses)
  - James → Android

## Credentials (local only — do not commit secrets)

- Meta App ID: `976923878551328`
- Client Token: stored locally
- Team ID: `P6BXM952TY`
- Bundle ID: `com.collectivemind.vision`
- Universal Link placeholder: `https://example.com/wearables`

## Next Immediate Steps

1. Install app on physical iPhone.
2. Enable Developer Mode in Meta AI app once glasses arrive (expected today, Friday, December 11, 2026).
3. Wire registration + handleUrl callback and test with Mock Device Kit, then physical glasses.
4. Run first glasses connection test.

## Related

- Platform decision: `docs/PLATFORM_DECISION.md`
- iOS setup notes: `docs/ios_dat_setup.md`
- Merged PR: #10
