# Android Studio and Meta Wearables Android Build Handoff

## Official Android Studio download

https://developer.android.com/studio

Android Studio is the desktop development environment required to build the Android application. It installs on a Windows, macOS, or Linux computer; it is not installed on the Motorola Android phone.

## Official Meta Wearables Device Access Toolkit (DAT) SDK

https://github.com/meta/meta-wearables-dat-android

The Meta repository supplies the Android SDK and its official sample application. The SDK is a development dependency; it is not the APK that gets installed on the phone.

## Requested handoff for Robbie (@rudzi213)

1. Install Android Studio on a supported Windows, macOS, or Linux computer.
2. Install the Android SDK platform/build tools required by the current Meta CameraAccess sample (the project setup notes specify Android SDK 36 and JDK 17+, subject to rechecking the sample's current requirements).
3. Clone the official Meta DAT repository and build its unmodified CameraAccess sample first.
4. Use the official sample as the known-good reference when integrating the Vision-Eyesight Android app.
5. Provide a signed or debug APK suitable for installation on the target Motorola Android device, together with the build variant, commit/source revision, build instructions, and any required setup steps.
6. Report whether the build uses MockDeviceKit or has been verified with physical Ray-Ban Meta glasses. A mock build must not be described as a successful physical-glasses test.

## Scope and safety

- Keep the first milestone to authorized Meta DAT connection and live camera preview.
- Do not include credentials, client tokens, or secrets in the repository, issue comments, screenshots, or chat. Keep local credentials in ignored local configuration.
- Do not add audio, cloud upload, continuous recording, or background streaming to this initial preview milestone.
- Do not claim the APK, SDK integration, or physical-glasses connection is ready until the relevant build and device tests have been verified.

## Acceptance evidence

- Android Studio and Gradle build result.
- APK artifact and checksum, with installation instructions.
- Meta DAT configuration/registration status (without exposing secrets).
- Test result on the Motorola device; separately identify any physical-glasses test.
