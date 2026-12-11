# Android CI debug signing

The Android application ID is `com.collective.vision`. Android only permits an in-place update when the installed app and incoming APK have compatible signing certificates.

GitHub-hosted runners are disposable. Without an explicitly configured signing identity, Gradle's default debug keystore may be regenerated between runs. Such an APK is suitable for a clean install, but must not be advertised as a reliable update over an APK from another run.

## Required GitHub Actions secrets

Configure these repository secrets to enable stable CI debug signing:

- `ANDROID_DEBUG_KEYSTORE_BASE64`: the base64-encoded JKS keystore bytes.
- `ANDROID_DEBUG_KEYSTORE_PASSWORD`: the keystore password.
- `ANDROID_DEBUG_KEY_ALIAS`: the key alias.
- `ANDROID_DEBUG_KEY_PASSWORD`: the key password.

Create and retain the keystore securely outside the repository. Back it up in an approved password manager or secure vault. Never commit the keystore, passwords, or private signing material. Do not reuse the production/release signing key for debug builds.

After all four secrets are configured, the Android workflow uses that same keystore for distributable debug APKs and uploads the artifact as `collective-vision-debug-apk`. If the secrets are missing, the workflow still runs tests but clearly labels its APK artifact `collective-vision-debug-apk-clean-install-only` and records that cross-run update compatibility is not guaranteed.

## Validation required after secret setup

1. Build APK A in one workflow run and APK B in a later run.
2. Compare the package ID and signing certificate fingerprints.
3. Install APK A, then install APK B over it without uninstalling.
4. Confirm app-local data remains intact.
5. Confirm the keystore and secrets do not appear in logs, repository files, or artifacts.

This configuration does not change production signing or establish a Play Store release process.
