# Store release checklist

**Status:** required before any store or TestFlight build that includes on-device ML Kit. Not a store submission.

**Date:** 2026-12-13

Robbie decided on 2026-12-13 to keep bundled ML Kit face detection and to disclose its metrics before any store build.

## ML Kit and Play services telemetry

Sources, both last modified 14 May 2025:

- ML Kit terms, Privacy section: https://developers.google.com/ml-kit/terms
- Android data disclosure: https://developers.google.com/ml-kit/android-data-disclosure

Google's terms say processing of input such as images and video happens fully on the device, and that ML Kit does not send that input or the resulting outputs to Google servers. On that wording, the telemetry channel does not send frames, faces, or images.

The same terms say the APIs may contact Google for bug fixes, updated models, and hardware-accelerator compatibility, and that they send performance and utilization metrics. The Android data-disclosure page lists, for every feature including bundled ones:

- device manufacturer, model, OS version and build, and available ML accelerators
- package name and app version
- a per-installation identifier that is not meant to identify a person or a physical device
- latency
- API configuration such as image format and resolution
- input and output size
- feature version
- event type, such as initialization, model download, detection, and resource release
- error codes

Collected data is described as encrypted in transit with HTTPS and not transferred to third parties by ML Kit. There is no public switch to turn the channel off. This repository does not remove the transport service.

## Before any store build

- [ ] Name this metrics channel in the Play Console data-safety form and the App Store privacy labels.
- [ ] Name it in the app privacy notice that ships with that build.
- [ ] Do not ship until Robbie, or another designated human, has checked those labels and the notice against the pages above.

Face-detection recall on a licensed photographic fixture is a separate measurement. It is not done. Do not describe face blur as measured for store distribution until that fixture has been reviewed and run on the pilot phones.
