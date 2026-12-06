# Collective Vision — iOS TestFlight Release Checklist

**App name:** Collective Vision  
**Bundle identifier:** `com.collectivemind.vision`  
**Minimum iOS version:** 18.0  
**Distribution:** TestFlight beta upload; tester distribution is a separate approval step.

## What this automation does

The manual GitHub Actions workflow `.github/workflows/ios-testflight.yml`:
1. Requires an explicit `YES` confirmation.
2. Archives the iOS app for a generic iPhone destination.
3. Uses Xcode automatic signing with an App Store Connect API team key.
4. Exports an App Store Connect IPA.
5. Uploads the IPA to TestFlight processing using Fastlane.
6. Does **not** automatically distribute the build to testers or submit it for external beta review.

The workflow is intentionally manual. A normal push or pull request cannot upload an app to Apple's service.

## Apple account prerequisites

An authorized Apple team member must complete these steps outside GitHub:

1. Confirm the organization/person has an active Apple Developer Program membership.
2. In App Store Connect, create the **Collective Vision** iOS app record with bundle ID `com.collectivemind.vision`.
3. Confirm the App Store Connect API is enabled for the team. Apple's documentation says the Account Holder requests API access.
4. Create a **Team API Key** with the minimum role permissions that permit automatic signing/provisioning and uploading builds. Apple makes the private `.p8` file downloadable only once; store it securely.
5. Record the Apple Team ID, API Key ID, and Issuer ID.

Official references:
- [Apple TestFlight overview](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/)
- [Apple upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds)
- [App Store Connect API setup](https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api/)
- [Create App Store Connect API keys](https://developer.apple.com/documentation/AppStoreConnectAPI/creating-api-keys-for-app-store-connect-api)
- [Fastlane App Store Connect API authentication](https://docs.fastlane.tools/app-store-connect-api/)

## GitHub Actions secrets

Add these under the repository's **Settings → Secrets and variables → Actions → Repository secrets**. Do not add them to source files, issues, PR comments, or this document.

| Secret name | Value |
|---|---|
| `APPLE_TEAM_ID` | Apple Developer Team ID |
| `APP_STORE_CONNECT_API_KEY_ID` | Team API Key ID |
| `APP_STORE_CONNECT_ISSUER_ID` | App Store Connect Issuer ID |
| `APP_STORE_CONNECT_API_PRIVATE_KEY` | Full contents of the downloaded `.p8` private-key file |

The workflow writes the private key only to a temporary file on the GitHub-hosted macOS runner and removes it at the end. It does not commit or print the key.

## Run the upload

After the app record and four secrets are configured:

1. Open the repository's **Actions** tab.
2. Select **Collective Vision iOS TestFlight Upload**.
3. Choose **Run workflow** on the intended branch (normally `main` after the iOS restoration work is merged).
4. Select `YES` for the explicit upload confirmation.
5. Review the archive/export/upload result.

The build number is set from the GitHub Actions workflow run number. The marketing version remains the version in the Xcode project until deliberately changed.

## After upload

1. Wait for Apple to finish processing the build in App Store Connect.
2. Review any compliance or export questions Apple presents.
3. Add the approved build to an internal or external TestFlight group.
4. Invite Robbie using his Apple Account email, or create a restricted public invitation link if that is the chosen distribution method.
5. If Robbie is an external tester, the first build may require TestFlight App Review before he can install it. Apple documents that subsequent builds may not require a full review.
6. Send Robbie the official TestFlight invitation. Do not send an IPA or signing credential by text.

### Robbie's tester invitation

For a one-person iPhone beta, prefer inviting Robbie as an **external TestFlight tester** rather than granting him an App Store Connect team role solely to install the app.

1. In App Store Connect, open the app's **TestFlight** tab.
2. Complete the required beta **Test Information**, including a beta description and feedback email.
3. Create an external testing group such as `Robbie iPhone Beta`.
4. Add the uploaded build to that group and provide concise "What to Test" instructions.
5. Submit the first external build for TestFlight App Review. Wait until Apple approves it.
6. Create a public invitation link for that group, restrict it to compatible iPhone devices if appropriate, and set the tester limit to one.
7. Send the invitation link directly to Robbie by text. Do not post it publicly.
8. After Robbie accepts, verify his tester installation/status in App Store Connect.

If the project owner instead chooses internal testing, Robbie must first be added as an App Store Connect user with an appropriate role. Do not grant that account role merely as a workaround for installing the app.

Apple notes that external beta builds may require review, and the first build submitted to an external group requires a full review. Public links can be limited by device criteria and tester count:
- [Invite external testers](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers)
- [Provide TestFlight test information](https://developer.apple.com/help/app-store-connect/test-a-beta-version/provide-test-information)

## Release limitations

- The workflow has not been run because Apple Team/API credentials and the App Store Connect app record have not been verified.
- A successful simulator test is not proof of an archive, signing, upload, TestFlight processing, or physical iPhone installation.
- The current Hive endpoint is a staging target. This release workflow does not make the backend production-ready or provision Robbie's node credentials.
- The iOS app's Hive role must still be provisioned and verified by the trusted backend after installation.
