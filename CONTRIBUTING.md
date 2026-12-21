# Contributing to Pigeon

Start with a sentence you tried to dictate and the result you expected. A short example often explains an insertion or formatting issue better than a screen recording.

## Report a problem

[Open an issue](https://github.com/yiaany/Pigeon/issues/new/choose) with your Pigeon version, macOS version, chip, keyboard layout, shortcut and destination app. Describe whether text appeared in History, in the destination, in both or in neither. For a recognition issue, include the languages and an invented sentence that reproduces it.

Remove real transcripts, clipboard contents, personal names, file paths and credentials. For sensitive reports, read [SECURITY.md](SECURITY.md) first.

## Build on a Mac

Use an Apple silicon Mac running macOS 15 or later, Xcode with Swift 6.2 or later, and the Metal Toolchain. Install the toolchain in Xcode’s Components settings if Metal compilation fails.

1. Fork the repository and clone your fork.
2. Open `Wispr.xcodeproj`. The shared scheme and module keep their original name. The product is `Pigeon.app`.
3. Choose your development team for both targets in Signing & Capabilities. Keep local signing changes out of your pull request.
4. Select the **Wispr** scheme, choose **My Mac**, then run. Quit any other instance before testing global shortcuts.

The app shares its settings, dictionary and history with other builds using the same bundle identifier. Use a separate macOS account for destructive manual tests. Automated tests use disposable databases and a private pasteboard.

## Make a change

- Open a discussion in an issue before changing a default shortcut, adding a network service or migrating stored data.
- Start a branch from `main`. Keep each commit focused and use English subjects such as `fix: preserve the clipboard when focus changes`.
- Follow the existing Swift conventions. Keep menu and window work on the main actor. Keep audio and model work off the UI thread.
- Edit `project.yml` and the generated project together for build changes. The Sources and Tests folders are synchronized. Keep the package lock unless you intend to update dependencies.
- Preserve local transcription. Avoid logging speech, transcript content, field context or clipboard data.

## Check your work

Run **Product → Test**. For a command-line run with your local signing configuration, use

```sh
xcodebuild -project Wispr.xcodeproj -scheme Wispr \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath .build test
```

For speech tests, install FFmpeg and the Samantha, Thomas, Paulina, Anna and Milena macOS voices. Run `zsh Tools/Fixtures.zsh` from the repository root, then run the suite again. The script downloads pinned model assets to `.build/TestModels` and synthesizes [sample phrases](Tools/Multilingual.tsv). Run `zsh Tools/Languages.zsh` to regenerate just the five-language set and the two mixed clips.

Speech tests return early when their fixtures are absent. Look for the three original samples and seven `Language fixture` lines in the test log. The latter check keywords in five languages and both halves of the English–French and English–Spanish clips. The [timing study](docs/BENCHMARKS.md) is separate from these checks.

| Change | Manual check |
| --- | --- |
| Shortcuts | Try hold, tap, repeat, Escape and focus loss. Type the individual keys of a chord. |
| Paste | Use a disposable draft. Switch fields mid-delivery, try an empty history, delete the latest entry and check clipboard restoration. |
| Interface | Check both themes, Reduce Motion, the smallest window and a second display. Inspect the generated fixtures in `.impeccable/review`. |
| Recognition | Compare the same clips and model revision. Report hardware, sample count and timing boundaries with [measurement notes](docs/BENCHMARKS.md). |

## Send a pull request

Explain the user-visible effect and link the issue. Include the checks you ran, anything untested, and before/after images for visual changes. Keep unrelated formatting, generated releases, personal configuration and signing materials out of the diff. New dependencies need a purpose, license review and updated notices.

Maintainers can follow the [release checklist](docs/RELEASING.md). Contributions are covered by the [Apache 2.0 license](LICENSE).
