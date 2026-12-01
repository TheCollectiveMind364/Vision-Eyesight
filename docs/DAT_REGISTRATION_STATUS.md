# DAT Registration Status

**Updated:** November 30, 2026 (evening)

Robert is actively creating the Meta Wearables developer account and DAT application at https://wearables.developer.meta.com/.

- Organization + project creation in progress.
- Application ID and Client Token will be generated there and kept **local only**. Never commit them.

## Platform decision (Nov 30 evening)
**Start with iOS.** Robert has the Ray-Ban Meta Gen 2 glasses and an iPhone. The first working prototype will be an iOS app so he can test the live camera preview himself.

Android remains a later target (see Issue #2). Official Meta CameraAccess sample and DAT support both platforms.

## Hardware timing
- Glasses ordered; **expected arrival: December 22, 2026**.
- Meta AI app is already installed on Robert’s iPhone.
- Developer Mode is being enabled now (Settings → App Info → tap version 5 times). This can be done before the glasses arrive and stays on.

### What can happen before Dec 22
- Finish DAT project creation and save Application ID + Client Token locally.
- Scaffold the iOS project and test with Meta’s Mock Device Kit (no physical glasses required).

### What waits until Dec 22
- Pairing the actual glasses.
- Real camera-preview testing on hardware.

See Issue #2 for the full MVP checklist (now iOS-first).
