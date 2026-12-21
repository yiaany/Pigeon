# Pigeon for Mac

Native English-language dictation for Apple Silicon, macOS 15+. After the optional model download, recognition uses local MLX/Metal and Core ML. No accounts or cloud transcription.

## First use

Open Pigeon, choose **Download model**, and allow Microphone and Accessibility for Pigeon. If another app or macOS Dictation owns Fn, change the shortcut in Settings. Keep Pigeon running in the menu bar.

- In **Settings → Dictation shortcut**, click the key, press your shortcut and release it to save. Hold modifiers first if needed, then press two or more keys together in any order. You can also use modifiers alone, a modifier with one key, or a single F-key. When using a multi-key shortcut, press its regular keys within 200 ms of one another. Their individual inputs may be delayed until release or that deadline. **Esc** cancels editing. The reset arrow restores **fn**. Choose an unused shortcut because it applies across apps.
- Hold **fn** (or your shortcut) to talk, then release to finish. Tap once or twice to start hands-free, then tap again to finish. **Esc** cancels. Undo is available for six seconds.
- Hold the shortcut for a compact live meter. Hover over it or use hands-free to reveal Cancel and Finish. Drag the waveform to the left, bottom or right edge. During a drag, Esc restores the previous position. The edge is remembered across launches.
- Settings → Recording bar lets you choose the edge and enable optional start and stop sounds. The real start cue waits for the first measured audio buffer. Run `swift Tools/Cues.swift` to regenerate the two original sounds.
- Start dictating in a text field. Pigeon checks the focused window and field with Accessibility, then sends a single paste to that app. When the destination changes, use History to copy the transcript. The Dictate button inside Pigeon records directly to History.
- Dictionary entries provide spelling hints. “Heard as” is an exact, case-insensitive phrase replacement. Up to 40 recent spellings and 10 identifier-like words preceding the caret are considered for the local prompt. No nearby text is stored in history.

Text, statistics and dictionary entries live in `~/Library/Application Support/dev.yiaany.Wispr/history.sqlite`. Audio is held in memory. The separately downloaded `Rumble-8bit-v1` folder contains [Rumble 2 Flash 8-bit](https://huggingface.co/TypeWhisper/Rumble-2-Flash-8bit) (Reson8, TypeWhisper conversion, Apache 2.0) and [Silero VAD Core ML](https://huggingface.co/FluidInference/silero-vad-coreml) (FluidInference conversion). Model revisions and hashes are pinned in `ModelFiles.swift`.

## Desktop

Home groups dictations by day. Hover over a transcript to copy or delete it. The search button searches all transcripts. Insights shows all-time totals and word counts by app. Use Dictionary to manage spellings and replacements, and Style to adjust digits, filler words and repetitions. The Style example updates as you change each option.

Use Control–Command–S to collapse the sidebar and Command–Comma to open Settings. Choose System, Light or Dark in Settings, or use the sun or moon in the title bar to switch directly.

## Development

Open `Wispr.xcodeproj` in Xcode with Swift 6.2+ and the Metal Toolchain. Select your Apple Development team for both targets and use the shared Wispr scheme. `project.yml` is the XcodeGen source of truth. The folders are synchronized, so adding Swift files does not require regeneration. Dependencies are locked; the MLX Audio fork reads the stop IDs from the tokenizer. The app uses hardened runtime and requires consistent signing of embedded frameworks. Sparkle stays inactive until an appcast URL and public signing key are configured. Distribution outside development machines requires Developer ID signing and notarization.

The test suite uses a disposable database and private pasteboard. To include real inference in tests, `zsh Tools/Fixtures.zsh` prepares a verified model and synthetic English, Russian and mixed-language speech under `.build` using macOS voices and FFmpeg. Use Product → Test. Synthetic clips exercise the pipeline, not general recognition quality or microphone latency. Check physical Fn behavior and target apps manually, including browser, IDE, terminal, switching windows, and Bluetooth changes.

For the OpenCode insertion regression, use an unsent draft with the caret between two words. Dictate twice and verify both phrases appear once, in order, at the caret. Undo each paste and check that the original draft and clipboard survive. An Accessibility setter returning success is not evidence that a web editor actually took the text.

The app builds as `Pigeon.app`. Keep the existing bundle identifier and support folder so older settings, models and history remain available. To regenerate the Dock icon, run `swift Tools/Icon.swift` followed by `iconutil -c icns .build/Pigeon.iconset -o Sources/Pigeon.icns`.
