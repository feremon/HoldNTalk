# Releasing HoldNTalk

Releases are built by GitHub Actions (`.github/workflows/release.yml`). Pushing a version tag builds the app on a macOS runner, packages a DMG and publishes it on the repository's Releases page with a SHA-256 checksum.

## Cut a release

1. Make sure `main` has everything you want to ship.
2. Tag it and push the tag:

   ```bash
   git checkout main && git pull
   git tag v1.0.0
   git push origin v1.0.0
   ```

3. Watch the run under the **Actions** tab. When it finishes, the release appears under **Releases** with `HoldNTalk-1.0.0.dmg` attached.

Tags must look like `v1.2.3` or `v1.2`. A suffix such as `v1.2.0-beta.1` publishes a pre-release. The version from the tag is written into the app's `Info.plist`, so you don't need to edit it by hand. The build number is the workflow run number.

If a run fails, fix the problem on `main`, then move the tag and push it again:

```bash
git tag -f v1.0.0 && git push -f origin v1.0.0
```

If the release already exists, the workflow replaces its DMG instead of making a second release.

## Test builds without releasing

- **Pull requests** that change the build files (`build.sh`, `make-dmg.sh`, `Package.*`, `Info.plist`, `Resources/`, the workflow) build an unsigned DMG as a check.
- **Manual runs:** Actions tab > Release > Run workflow. This builds a DMG, signed and notarized if the secrets below are set, without publishing a release.

Either way the DMG is attached to the run as an artifact for 14 days.

## Signing and notarization (optional)

Without any secrets, the workflow still publishes a DMG, but it is only ad-hoc signed. macOS then blocks it on first launch, and people have to go to System Settings > Privacy & Security and click **Open Anyway**. The release notes say this automatically.

To ship a build that opens normally, you need a paid [Apple Developer Program](https://developer.apple.com/programs/) membership ($99 a year). Then add the secrets below under **Settings > Secrets and variables > Actions > New repository secret**. Signing and notarization switch on by themselves once the secrets exist. Pull request builds are never signed.

### Code signing

| Secret | What to put in it |
| --- | --- |
| `MACOS_CERTIFICATE_P12_BASE64` | Your **Developer ID Application** certificate and private key, exported from Keychain Access as a `.p12`, then base64-encoded: `base64 -i DeveloperID.p12 \| pbcopy` |
| `MACOS_CERTIFICATE_PASSWORD` | The password you chose when exporting the `.p12` |
| `MACOS_SIGNING_IDENTITY` | Optional. The full name, e.g. `Developer ID Application: Jane Doe (AB12CD34EF)`. If left out, the first Developer ID Application certificate in the `.p12` is used. |

To create the certificate: in Xcode, open Settings > Accounts > Manage Certificates, click **+** and choose **Developer ID Application**. Then in Keychain Access, find it under My Certificates, right-click it and choose Export.

### Notarization

Notarization needs signing too. Pick **one** of these two sets.

**Option A: App Store Connect API key (recommended)**

Create a key at [App Store Connect > Users and Access > Integrations > App Store Connect API](https://appstoreconnect.apple.com/access/integrations/api) with the Developer role.

| Secret | What to put in it |
| --- | --- |
| `APPSTORE_API_KEY_P8_BASE64` | The downloaded `AuthKey_XXXXXXXXXX.p8`, base64-encoded: `base64 -i AuthKey_XXXXXXXXXX.p8 \| pbcopy` |
| `APPSTORE_API_KEY_ID` | The key's ID, e.g. `XXXXXXXXXX` |
| `APPSTORE_API_ISSUER_ID` | The Issuer ID shown above the keys list |

**Option B: Apple ID with an app-specific password**

| Secret | What to put in it |
| --- | --- |
| `APPLE_ID` | The email of your Apple Developer account |
| `APPLE_APP_SPECIFIC_PASSWORD` | An app-specific password from [account.apple.com](https://account.apple.com) > Sign-In and Security |
| `APPLE_TEAM_ID` | Your 10-character Team ID from the [Membership page](https://developer.apple.com/account#MembershipDetailsCard) |

When notarization succeeds, the workflow staples the ticket to the DMG and checks it with Gatekeeper before publishing.

## Building a DMG locally

```bash
./build.sh
./make-dmg.sh            # writes build/HoldNTalk.dmg
```

Set `SIGN_IDENTITY="Developer ID Application: ..."` before both commands to sign with your own certificate.
