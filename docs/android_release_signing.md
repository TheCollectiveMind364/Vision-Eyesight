# Android release signing and safe update migration

The CI debug APK is for development and automated testing. GitHub-hosted runners are temporary, so their default debug signing identity is not a stable release identity. Do not treat debug APK artifacts from separate runs as update-compatible.

## Persistent release signing

The Android Gradle build supports a persistent owner-managed keystore. The Android workflow produces a signed release APK only when all four GitHub Actions repository secrets are configured:

- `ANDROID_KEYSTORE_BASE64` — base64-encoded keystore file
- `ANDROID_KEYSTORE_PASSWORD` — keystore password
- `ANDROID_KEY_ALIAS` — signing key alias
- `ANDROID_KEY_PASSWORD` — signing key password

Generate the keystore locally with a trusted JDK, for example:

```sh
keytool -genkeypair -v \
  -keystore collective-vision-release.jks \
  -alias collective-vision \
  -keyalg RSA -keysize 4096 -validity 10000
```

Encode the file locally (Linux/macOS):

```sh
base64 collective-vision-release.jks | tr -d '\\n'
```

Add the encoded value and passwords directly in GitHub repository Settings → Secrets and variables → Actions. Never paste keystore files, passwords, private keys, or base64 keystore contents into chat or commit them to Git. Keep an offline backup of the keystore and passwords; losing them prevents future in-place updates.

When configured, CI uploads the signed artifact as `collective-vision-signed-release-apk`. The ordinary debug artifact remains a test build.

## Existing installation caution

A new persistent release key cannot update an app already installed with a different signing certificate. The repository's earlier CI debug builds did not use a persistent release keystore, so an update-signature mismatch is possible. Do not uninstall the current app or clear its data until its local data has been exported or confirmed disposable and a deliberate one-time migration is approved.

The app version is advanced to versionCode 2. No existing installation is modified by this repository change.
