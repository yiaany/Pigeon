# Shipping a Pigeon release

Pigeon checks the stable GitHub release for a signed `appcast.xml`. The disk image and feed travel together. An ordinary source tag or a release without the feed cannot deliver an update.

1. Bump the marketing version and increment the integer build number in `project.yml` and the Xcode project. Sparkle compares build numbers. Keep the bundle identifier and update key stable.
2. Add a short user-facing entry in `docs/releases/<version>.html` and update the changelog. Resolve packages under `.build`, run `sh Tools/Notices.sh`, review license changes, and run the tests with speech fixtures.
3. Archive the Wispr scheme and export Pigeon.app with **Developer ID Application** signing and hardened runtime. Verify the nested Sparkle helpers. Use a Developer ID export for public distribution. Apple Development builds are local previews.
4. The release Mac needs the matching Sparkle identity under the Keychain account `dev.yiaany.Pigeon` and an Apple notarytool Keychain profile. Check the public key against `SUPublicEDKey`. Never generate a replacement for a routine release. Keep a secure backup outside this repository.
5. Build the disk image from the project root.

```sh
python3 -m venv .build/packaging
.build/packaging/bin/pip install dmgbuild==2.0.0
NOTARY_PROFILE=PigeonRelease Tools/package.sh /path/to/Pigeon.app
```

Without a notary profile the script produces a preview for local checks. The script verifies code signing, builds the drag-to-install layout, checks the image, staples when configured, and signs and verifies both the archive and the feed. Do not edit a signed asset. Regenerate the complete set if anything changes.

6. Inspect the mounted image, verify Gatekeeper acceptance of the downloaded app, and test upgrading a previous build on a separate Mac. Confirm that settings and history survive. Check the appcast URLs, architecture, minimum OS and build number.
7. Prepare a GitHub draft tagged `v<version>` targeting the reviewed commit. Attach the DMG, `appcast.xml` and `SHA256SUMS` from `build/v<version>`. Keep internal previews in draft. Publish the approved stable version as **Latest**.
8. Check [the stable feed](https://github.com/yiaany/Pigeon/releases/latest/download/appcast.xml) from a signed-out session. In the previous version choose **Check for Updates** and complete the upgrade. If a rollback is necessary, ship the corrected binary with a higher build number.

See [Sparkle publishing](https://sparkle-project.org/documentation/publishing/) and [update settings](https://sparkle-project.org/documentation/customization/).
