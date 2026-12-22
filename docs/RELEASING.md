# Publishing Pigeon

The release Mac builds and signs the app, disk image update and Sparkle feed. [GitHub Actions](../.github/workflows/release.yml) checks the signed draft, publishes it as Latest and downloads the public files for verification. The signing key stays in the Mac’s Keychain.

## Prepare a version

1. Bump `MARKETING_VERSION` and increment `CURRENT_PROJECT_VERSION` in `project.yml`. Run `xcodegen generate` and review the project diff. Keep the existing app identifier for continuity with local installs.
2. Update the changelog and README download links. Create `docs/releases/<version>.md` for GitHub and `docs/releases/<version>.html` for the update dialog. Use the versioned download link near the top. Disclose the actual signing and notarization status.
3. [Run the tests](../CONTRIBUTING.md#check-your-work) including the speech samples. Run `sh Tools/Notices.sh` after dependency changes and review the licenses. Push the reviewed commit to main.
4. Use the original signing Mac or restore the existing Sparkle key for account `dev.yiaany.Pigeon` from your secure backup. Never commit or upload a private key. Changing this key breaks the update path for existing installations.

## Build and inspect

Use Xcode with the Metal Toolchain. Accept the reviewed MLX build plugin in Xcode if prompted. Install dmgbuild in a local environment once.

```sh
python3 -m venv .build/packaging
.build/packaging/bin/pip install dmgbuild==2.0.0
xcodebuild -project Pigeon.xcodeproj -scheme Pigeon -configuration Release \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath .build \
  -disableAutomaticPackageResolution build
Tools/package.sh
```

With Apple Development signing, macOS may block the first launch. Sparkle verifies update integrity independently of Apple notarization. For a notarized build, export the app with Developer ID Application and run `NOTARY_PROFILE=PigeonRelease Tools/package.sh /path/to/Pigeon.app` with the corresponding local notarytool profile.

Mount the DMG from `build/v<version>`. Check the Applications link and test launch, dictation and permissions on a second Mac when available. Keep all three generated files together.

## Publish

With GitHub CLI authenticated, OpenSSL 3 or newer on PATH and a clean checkout of the reviewed main commit, run **`Tools/publish.sh`**. This publishes publicly after verification. It creates a draft with the DMG, signed feed and checksums, then starts the **Publish Pigeon** workflow with the version tag. Follow it in [Actions](https://github.com/yiaany/Pigeon/actions/workflows/release.yml).

The workflow checks the commit, version, architecture, identifiers, URLs, file sizes, checksums and both Ed25519 signatures. After the first release, it also compares the version and build number against the previous signed feed. A failed preflight leaves the draft unpublished. Fix the issue, update the draft target and assets as needed and run `gh workflow run release.yml --ref main -f tag=v<version>`. If the public download check fails after publication, check [the live feed](https://github.com/yiaany/Pigeon/releases/latest/download/appcast.xml) before taking action. Ship corrections as a new version with a higher build number.

Test **Check for Updates** from an older installed build. Confirm relaunch, history and settings. Pigeon checks roughly hourly while running and prompts before installing.

[Apple’s guidance](https://support.apple.com/en-us/102445) · [Sparkle publishing](https://sparkle-project.org/documentation/publishing/)
