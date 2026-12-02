# Collective Vision — Android Setup Step 1

**Purpose:** Establish a reproducible native Android build using Meta's official CameraAccess sample as the integration reference. This document records verified setup inputs; it does not claim the Collective Vision app has been built.

## Confirmed starting point

- Repository: `TheCollectiveMind364/Future-Endeavors`
- App workstream: `apps/collective-vision-android/`
- Hardware target: Ray-Ban Meta Gen 2
- Phone target: Android; owner has reported a Motorola phone running Android 16.
- Current Collective source: provider-neutral Kotlin session-state foundation only.
- Current gap: the Collective app directory has no Gradle wrapper, Gradle settings/build files, Android manifest, or runnable app shell.

## Current official Meta baseline reviewed

The official Meta CameraAccess sample currently documents these prerequisites:

- Android Studio Narwhal (2025.1.1) or newer
- JDK 17 or newer
- Android SDK 36 or newer
- Meta AI app installed on the Android test phone
- Developer Mode enabled in the Meta AI app for development builds
- Supported Meta glasses for hardware testing; physical glasses are optional for initial development because MockDeviceKit can simulate a device

The current official sample version catalog reviewed uses:
- Android Gradle Plugin: 8.11.1
- Kotlin: 2.2.21
- Meta DAT SDK: 1.1.0
- Compile SDK: 36
- Minimum SDK: 31
- Java/Kotlin bytecode target: 17

These are a snapshot of the official sample's current files, not a promise that every future SDK release will retain the same versions. Recheck the official sample before upgrading.

## Official source files reviewed

- CameraAccess README: https://github.com/meta/meta-wearables-dat-android/blob/main/samples/CameraAccess/README.md
- Version catalog: https://github.com/meta/meta-wearables-dat-android/blob/main/samples/CameraAccess/gradle/libs.versions.toml
- App Gradle configuration: https://github.com/meta/meta-wearables-dat-android/blob/main/samples/CameraAccess/app/build.gradle.kts
- Android manifest: https://github.com/meta/meta-wearables-dat-android/blob/main/samples/CameraAccess/app/src/main/AndroidManifest.xml
- Official Android SDK repository: https://github.com/meta/meta-wearables-dat-android

## Setup sequence

1. On a Windows, macOS, or Linux computer, install Android Studio Narwhal (2025.1.1) or newer.
2. Install/select JDK 17 or newer and Android SDK 36 through Android Studio's SDK Manager.
3. Clone the official Meta Android DAT repository and open `samples/CameraAccess` as a project.
4. Let Android Studio sync Gradle; build the unmodified sample before changing code.
5. If a physical glasses device is not yet available, use the sample's MockDeviceKit debug flow to simulate pairing and camera frames.
6. Once the untouched sample builds, use it as the known-good reference while creating the Collective Vision app shell and porting only the required connection/session/camera pieces.

## Credentials and security

- The current sample README shows `mwdat_application_id` and `mwdat_client_token` in the local `local.properties` file.
- Never paste credentials into chat, commit them to Git, put them in screenshots, or add them to tracked files.
- Keep local developer configuration ignored by Git and confirm the credentials are not present in a commit before pushing.
- The SDK artifacts are published to Maven Central; the reviewed setup guide says no separate SDK repository token is required.

## Scope controls

- First acceptance target remains: Ray-Ban Meta Gen 2 → authorized Meta DAT connection → Android live camera preview.
- Start with the minimum camera/session dependencies; do not add audio, cloud upload, AI-provider integration, continuous recording, or background streaming to the first preview milestone.
- Preserve visible camera/session state, explicit user control, and an immediate stop path.
- Mock-device success is not physical-glasses verification.
- A successful Gradle build is not proof of DAT registration or live camera streaming.

## Status

**In progress — reference and setup requirements reviewed.** No Android build has been run from this repository. No credentials have been requested or stored. The next execution dependency is access to a computer capable of running Android Studio.
