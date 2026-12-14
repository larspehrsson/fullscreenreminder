# FullscreenReminder: developer notes

How to build, sign, release and update FullscreenReminder. For what the app does, see the [README](README.md).

## Resetting Preferences

If you want to simulate a first-time launch or clear saved settings, quit the app and run:

```bash
defaults delete com.lars.FullscreenReminder
tccutil reset Calendar com.lars.FullscreenReminder
```

The first command clears all user defaults (reminder lead times, sound, calendar selection, etc.). The second removes Calendar permissions so macOS prompts again the next time you run the app.

## Building

```shell
Usage: ./build.sh [options]

Builds FullscreenReminder using 'swift build', assembles the .app bundle, signs it, and packages it into the dist/ directory.

Options:
  -h, --help                Show this help message and exit

Environment Variables:
  BUMP_BUILD=1              Auto-increment the build number (CFBundleVersion)
  BUMP_MARKETING_VERSION=1  Auto-increment the marketing version (CFBundleShortVersionString)
  NEW_MARKETING_VERSION=X.Y.Z
                            Set a specific marketing version
  CREATE_DMG=1              Create a DMG installer in addition to the ZIP
  SKIP_CODESIGN=1           Skip the codesigning and verification steps
  CODESIGN_IDENTITY="..."   Override the default codesigning identity
```

```shell
./build.sh
killall FullscreenReminder
cp -r "dist/FullscreenReminder.app" /Applications
open "/Applications/FullscreenReminder.app"
```

## Releases (GitHub Actions)

`.github/workflows/build.yml` builds a universal app on every push, signs it with the Developer ID certificate, notarizes and staples it, and packages a ZIP and a DMG. CI signs with [rcodesign](https://github.com/indygreg/apple-platform-rs) straight from the certificate file (`CODESIGN_P12_FILE`), not with `codesign` and a keychain: `ghrunner` never logs in, and macOS only lets `codesign` use a keychain's private key in a login session. The DMG is then left unsigned, because rcodesign's DMG signatures fail `codesign`'s check, but it is notarized and stapled like the app.

- **Push to `main`:** the files replace those on the [`latest`](https://github.com/larspehrsson/fullscreenreminder/releases/tag/latest) pre-release (version `1.1.<run number>`).
- **Push a tag `vX.Y.Z`:** a release `FullscreenReminder X.Y.Z` is created with the files:

  ```shell
  git tag v1.2.0 && git push origin v1.2.0
  ```

- **Pull requests / manual runs:** build only; the files are attached to the run as an artifact.

**Where it runs:** pushes to `main`, tags and manual runs build on a self-hosted runner on Lars's Mac (`mac-local-fullscreenreminder`), so they don't wait for GitHub's macOS pool. It runs as `ghrunner`, a hidden user with no password and no login, which can't read anyone's home folder: the runner is in `/Users/ghrunner/actions-runner-fullscreenreminder` and is started at boot by a system service, `/Library/LaunchDaemons/actions.runner.larspehrsson-fullscreenreminder.mac-local-fullscreenreminder.plist`, which also writes its logs to `/Users/ghrunner/Library/Logs/`. Pull requests build on GitHub's `macos-15`: the repository is public, and code from a fork's pull request must never run on that Mac. While the Mac is off or asleep, builds wait in the queue. To go back to GitHub's runners, set `runs-on: macos-15` in the workflow.

**Download totals:** every build replaces the files on `latest`, which starts GitHub's download counts at 0 again, so the publish step first adds the old files' counts to running totals in `downloads.json` on the release, and the release notes show them. "Downloads" are the ZIP and DMG; "update checks" are Sparkle fetching `appcast.xml`, about once a day for each copy in use, so a day's worth is a rough count of active installs. The totals start on 12 December 2026. To read them:

```shell
gh release download latest -p downloads.json -O - | jq
```

### In-app updates (Sparkle)

The app updates itself with [Sparkle](https://sparkle-project.org). Each build from `main` signs its ZIP with the Sparkle EdDSA key and publishes `appcast.xml` on the `latest` release; the app reads it from `SUFeedURL` in `Resources/Info.plist`, checks daily, and offers the update (or installs it, if "Automatically install updates" is on in Settings). Sparkle compares `CFBundleVersion`, which CI sets to the run number, so every new build from `main` is newer. Tagged `v*` releases are not in the feed.

The private key is the `SPARKLE_PRIVATE_KEY` secret and is also in the login keychain of the Mac that made it (account `fullscreenreminder`). Its public half is `SUPublicEDKey` in `Info.plist`; if the key is ever replaced, installed copies reject updates until they are reinstalled by hand. Export the key with:

```shell
.build/artifacts/sparkle/Sparkle/bin/generate_keys --account fullscreenreminder -x sparkle.key
```

Signing uses these repository secrets: `APPLE_CERTIFICATE` (base64 .p12), `APPLE_CERTIFICATE_PASSWORD`, `APPLE_SIGNING_IDENTITY`, `APPLE_API_KEY` (key ID), `APPLE_API_ISSUER`, `APPLE_API_PRIVATE_KEY` (contents of the .p8) and `SPARKLE_PRIVATE_KEY` (see above). Without them the app is signed ad-hoc and not notarized.

To notarize a local build, store a notarytool profile once (`xcrun notarytool store-credentials <profile>`) and run:

```shell
NOTARIZE=1 NOTARY_PROFILE=<profile> CREATE_DMG=1 ./build.sh
```
