# Wispr for Mac

Native English-language dictation for Apple Silicon, macOS 15+. After the optional model download, recognition uses local MLX/Metal and Core ML. No accounts or cloud transcription.

## First use

Open Wispr, choose **Download model**, and allow Microphone and Accessibility for Wispr. If another app or macOS Dictation owns Fn, change the shortcut in Settings. Keep Wispr running in the menu bar.

- Hold **fn** to talk, then release to finish. Tap once or twice to start hands-free, then tap again to finish. **Esc** cancels. Undo is available for six seconds.
- Click the meter to switch between the bottom and right edge of the screen.
- Start dictating in a text field. Wispr checks the focused window and field with Accessibility, then sends a single paste to that app. When the destination changes, use History to copy the transcript. The Dictate button inside Wispr records directly to History.
- Dictionary entries provide spelling hints. “Heard as” is an exact, case-insensitive phrase replacement. Up to 40 recent spellings and 10 identifier-like words preceding the caret are considered for the local prompt. No nearby text is stored in history.

Text, statistics and dictionary entries live in `~/Library/Application Support/dev.yiaany.Wispr/history.sqlite`. Audio is held in memory. The separately downloaded `Rumble-8bit-v1` folder contains [Rumble 2 Flash 8-bit](https://huggingface.co/TypeWhisper/Rumble-2-Flash-8bit) (Reson8, TypeWhisper conversion, Apache 2.0) and [Silero VAD Core ML](https://huggingface.co/FluidInference/silero-vad-coreml) (FluidInference conversion). Model revisions and hashes are pinned in `ModelFiles.swift`.

## Development

Open `Wispr.xcodeproj` in Xcode with Swift 6.2+ and the Metal Toolchain. Select your Apple Development team for both targets and use the shared Wispr scheme. `project.yml` is the XcodeGen source of truth. The folders are synchronized, so adding Swift files does not require regeneration. Dependencies are locked; the MLX Audio fork reads the stop IDs from the tokenizer. The app uses hardened runtime and requires consistent signing of embedded frameworks. Sparkle stays inactive until an appcast URL and public signing key are configured. Distribution outside development machines requires Developer ID signing and notarization.

The test suite uses a disposable database and private pasteboard. To include real inference in tests, `zsh Tools/Fixtures.zsh` prepares a verified model and synthetic English, Russian and mixed-language speech under `.build` using macOS voices and FFmpeg. Use Product → Test. Synthetic clips exercise the pipeline, not general recognition quality or microphone latency. Check physical Fn behavior and target apps manually, including browser, IDE, terminal, switching windows, and Bluetooth changes.

For the OpenCode insertion regression, use an unsent draft with the caret between two words. Dictate twice and verify both phrases appear once, in order, at the caret. Undo each paste and check that the original draft and clipboard survive. An Accessibility setter returning success is not evidence that a web editor actually took the text.
